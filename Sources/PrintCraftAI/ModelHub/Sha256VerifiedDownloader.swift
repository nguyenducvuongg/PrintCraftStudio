import CryptoKit
import Foundation
import PrintCraftCore

/// Streaming HTTP transfer abstraction enabling deterministic unit tests without network calls.
public protocol ModelTransferClient: Sendable {
    func downloadFile(
        from remoteURL: URL,
        to destinationURL: URL,
        expectedBytes: Int64?,
        onBytesReceived: @Sendable (_ received: Int64, _ total: Int64?) -> Void
    ) async throws
}

/// Default `URLSession` streaming implementation for production Model Hub downloads.
public struct URLSessionModelTransferClient: ModelTransferClient {
    private static let chunkFlushBytes = 65_536

    public init() {}

    public func downloadFile(
        from remoteURL: URL,
        to destinationURL: URL,
        expectedBytes: Int64?,
        onBytesReceived: @Sendable (_ received: Int64, _ total: Int64?) -> Void
    ) async throws {
        let request = URLRequest(url: remoteURL)
        let (bytes, response) = try await URLSession.shared.bytes(for: request)
        guard let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode) else {
            throw AIError.downloadFailed("Unexpected server response for '\(remoteURL.lastPathComponent)'.")
        }

        let totalBytes = http.expectedContentLength > 0 ? http.expectedContentLength : expectedBytes
        let fileManager = FileManager.default
        try fileManager.createDirectory(
            at: destinationURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        fileManager.createFile(atPath: destinationURL.path, contents: nil)
        let handle = try FileHandle(forWritingTo: destinationURL)
        defer { try? handle.close() }

        var buffer = Data()
        buffer.reserveCapacity(Self.chunkFlushBytes)
        var received: Int64 = 0

        for try await byte in bytes {
            try Task.checkCancellation()
            buffer.append(byte)
            if buffer.count >= Self.chunkFlushBytes {
                try handle.write(contentsOf: buffer)
                received += Int64(buffer.count)
                buffer.removeAll(keepingCapacity: true)
                onBytesReceived(received, totalBytes)
            }
        }
        if !buffer.isEmpty {
            try handle.write(contentsOf: buffer)
            received += Int64(buffer.count)
            onBytesReceived(received, totalBytes)
        }
    }
}

/// Model Hub service enforcing pinned Hugging Face URLs, >=2x free SSD guard, and streaming SHA-256 verification.
public actor Sha256VerifiedDownloader: AIModelHubProtocol {
    public static let bytesPerMb: Int64 = 1_048_576
    private static let hashChunkSize = 65_536

    public let storagePaths: StoragePaths
    private let transferClient: any ModelTransferClient
    private let availableDiskSpaceProvider: @Sendable (URL) throws -> Int64

    private let catalogOrder: [String]
    private var modelsById: [String: InstalledAIModel]
    private var activeDownloads: Set<String> = []

    public init(
        storagePaths: StoragePaths = .standard,
        catalogModels: [InstalledAIModel] = ModelCatalog.allModels,
        transferClient: any ModelTransferClient = URLSessionModelTransferClient(),
        availableDiskSpaceProvider: @escaping @Sendable (URL) throws -> Int64 = { url in
            try Sha256VerifiedDownloader.systemAvailableDiskBytes(at: url)
        }
    ) {
        self.storagePaths = storagePaths
        self.transferClient = transferClient
        self.availableDiskSpaceProvider = availableDiskSpaceProvider
        self.catalogOrder = catalogModels.map(\.modelId)
        var map: [String: InstalledAIModel] = [:]
        for model in catalogModels {
            map[model.modelId] = Self.reconcileWithDisk(model, storagePaths: storagePaths)
        }
        self.modelsById = map
    }

    public func catalog() async -> [InstalledAIModel] {
        for modelId in catalogOrder where !activeDownloads.contains(modelId) {
            if let existing = modelsById[modelId] {
                modelsById[modelId] = Self.reconcileWithDisk(existing, storagePaths: storagePaths)
            }
        }
        return catalogOrder.compactMap { modelsById[$0] }
    }

    public func downloadModel(
        modelId: String,
        onProgress: @Sendable (ModelDownloadProgress) -> Void
    ) async throws -> InstalledAIModel {
        guard let initialModel = modelsById[modelId] else {
            throw AIError.modelNotFound(modelId)
        }
        guard !activeDownloads.contains(modelId) else {
            throw AIError.downloadFailed("Download already in progress for '\(modelId)'.")
        }
        let (remoteURL, expectedSha) = try validatedPinnedSource(for: initialModel)
        try ensureSufficientDiskSpace(for: initialModel)
        try ensureModelDirectories()

        let fileName = safeModelFileName(for: initialModel, remoteURL: remoteURL)
        let targetURL = try IDValidator.safeChildURL(parent: storagePaths.modelsDir, childName: fileName)
        let stagingName = "\(initialModel.modelId)-\(UUID().uuidString).part"
        let stagingURL = try IDValidator.safeChildURL(parent: storagePaths.aiTempDir, childName: stagingName)

        activeDownloads.insert(modelId)
        defer {
            activeDownloads.remove(modelId)
            try? FileManager.default.removeItem(at: stagingURL)
        }

        return try await executeVerifiedDownload(
            initialModel: initialModel,
            remoteURL: remoteURL,
            expectedSha: expectedSha,
            fileName: fileName,
            targetURL: targetURL,
            stagingURL: stagingURL,
            onProgress: onProgress
        )
    }

    /// Downloads from a URL only if it matches a pinned entry in this hub's trusted catalog.
    public func downloadCustomURL(
        _ url: URL,
        onProgress: @escaping @Sendable (ModelDownloadProgress) -> Void = { _ in }
    ) async throws -> InstalledAIModel {
        guard let matched = pinnedModel(matching: url) else {
            throw AIError.untrustedModelSource
        }
        return try await downloadModel(modelId: matched.modelId, onProgress: onProgress)
    }

    public func deleteModel(modelId: String) async throws {
        guard var model = modelsById[modelId] else {
            throw AIError.modelNotFound(modelId)
        }
        if let relPath = model.localRelPath {
            let fileURL = try IDValidator.safeChildURL(parent: storagePaths.modelsDir, childName: relPath)
            if FileManager.default.fileExists(atPath: fileURL.path) {
                do {
                    try FileManager.default.removeItem(at: fileURL)
                } catch {
                    throw AIError.fileSystemError(error.localizedDescription)
                }
            }
        }
        model.localRelPath = nil
        model.status = model.category == .upscale2D ? .notInstalled : .phase2Planned
        modelsById[modelId] = model
    }

    public func verifyModelIntegrity(modelId: String) async throws -> Bool {
        guard var model = modelsById[modelId] else {
            throw AIError.modelNotFound(modelId)
        }
        guard let relPath = model.localRelPath else {
            if model.status == .ready {
                model.status = .notInstalled
                modelsById[modelId] = model
            }
            return false
        }
        let fileURL = try IDValidator.safeChildURL(parent: storagePaths.modelsDir, childName: relPath)
        guard FileManager.default.fileExists(atPath: fileURL.path),
              let expectedSha = model.expectedSha256,
              ModelCatalog.isValidSha256Hex(expectedSha) else {
            model.localRelPath = nil
            model.status = model.category == .upscale2D ? .notInstalled : .phase2Planned
            modelsById[modelId] = model
            return false
        }

        do {
            try await verifyFile(at: fileURL, expectedSha256: expectedSha)
            model.status = .ready
            modelsById[modelId] = model
            return true
        } catch AIError.checksumMismatch {
            model.status = .corrupted
            modelsById[modelId] = model
            return false
        }
    }

    /// Streams `url` through `CryptoKit.SHA256` and throws `AIError.checksumMismatch` if digest differs.
    public func verifyFile(at url: URL, expectedSha256: String) async throws {
        let normalizedExpected = expectedSha256.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let actualHex = try Self.computeSha256Hex(ofFileAt: url)
        guard ModelCatalog.isValidSha256Hex(normalizedExpected), actualHex == normalizedExpected else {
            throw AIError.checksumMismatch
        }
    }

    public static func computeSha256Hex(ofFileAt url: URL) throws -> String {
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw AIError.fileSystemError("File not found at '\(url.path)'.")
        }
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }

        var hasher = SHA256()
        while true {
            try Task.checkCancellation()
            let chunk = try handle.read(upToCount: hashChunkSize) ?? Data()
            if chunk.isEmpty {
                break
            }
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    public static func systemAvailableDiskBytes(at directory: URL) throws -> Int64 {
        var probe = directory.standardizedFileURL
        let fileManager = FileManager.default
        while !fileManager.fileExists(atPath: probe.path) {
            let parent = probe.deletingLastPathComponent()
            if parent == probe {
                break
            }
            probe = parent
        }
        let keys: Set<URLResourceKey> = [.volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey]
        let values = try probe.resourceValues(forKeys: keys)
        if let important = values.volumeAvailableCapacityForImportantUsage {
            return important
        }
        if let standard = values.volumeAvailableCapacity {
            return Int64(standard)
        }
        let attrs = try fileManager.attributesOfFileSystem(forPath: probe.path)
        if let freeSize = attrs[.systemFreeSize] as? NSNumber {
            return freeSize.int64Value
        }
        throw AIError.fileSystemError("Unable to determine free disk capacity for '\(probe.path)'.")
    }
}

private extension Sha256VerifiedDownloader {
    func executeVerifiedDownload(
        initialModel: InstalledAIModel,
        remoteURL: URL,
        expectedSha: String,
        fileName: String,
        targetURL: URL,
        stagingURL: URL,
        onProgress: @Sendable (ModelDownloadProgress) -> Void
    ) async throws -> InstalledAIModel {
        let modelId = initialModel.modelId
        let expectedBytes = initialModel.estimatedDownloadMb > 0
            ? Int64(initialModel.estimatedDownloadMb) * Self.bytesPerMb
            : nil

        emitProgress(
            model: initialModel,
            phase: .downloading,
            bytes: 0,
            totalBytes: expectedBytes,
            fraction: 0.0,
            message: "Starting download for \(initialModel.displayName)...",
            onProgress: onProgress
        )

        do {
            try await transferAndVerify(
                model: initialModel,
                remoteURL: remoteURL,
                expectedSha: expectedSha,
                expectedBytes: expectedBytes,
                stagingURL: stagingURL,
                targetURL: targetURL,
                onProgress: onProgress
            )
        } catch AIError.checksumMismatch {
            try? FileManager.default.removeItem(at: targetURL)
            updateStatus(modelId: modelId, status: .corrupted, localRelPath: nil)
            throw AIError.checksumMismatch
        } catch {
            updateStatus(modelId: modelId, status: initialModel.status, localRelPath: initialModel.localRelPath)
            throw error
        }

        var completed = modelsById[modelId] ?? initialModel
        completed.localRelPath = fileName
        completed.status = .ready
        modelsById[modelId] = completed

        emitProgress(
            model: completed,
            phase: .ready,
            bytes: expectedBytes ?? 0,
            totalBytes: expectedBytes,
            fraction: 1.0,
            message: "\(completed.displayName) verified and ready.",
            onProgress: onProgress
        )
        return completed
    }

    func transferAndVerify(
        model: InstalledAIModel,
        remoteURL: URL,
        expectedSha: String,
        expectedBytes: Int64?,
        stagingURL: URL,
        targetURL: URL,
        onProgress: @Sendable (ModelDownloadProgress) -> Void
    ) async throws {
        try await transferClient.downloadFile(
            from: remoteURL,
            to: stagingURL,
            expectedBytes: expectedBytes
        ) { received, total in
            let denom = max(1, total ?? expectedBytes ?? 1)
            let fraction = min(0.9, (Double(received) / Double(denom)) * 0.9)
            onProgress(ModelDownloadProgress(
                modelId: model.modelId,
                phase: .downloading,
                bytesDownloaded: received,
                totalBytes: total ?? expectedBytes,
                fractionCompleted: fraction,
                message: "Downloading \(model.displayName)..."
            ))
        }

        emitProgress(
            model: model,
            phase: .verifying,
            bytes: expectedBytes ?? 0,
            totalBytes: expectedBytes,
            fraction: 0.95,
            message: "Verifying SHA-256 checksum...",
            onProgress: onProgress
        )
        try await verifyFile(at: stagingURL, expectedSha256: expectedSha)

        let fileManager = FileManager.default
        if fileManager.fileExists(atPath: targetURL.path) {
            try fileManager.removeItem(at: targetURL)
        }
        try fileManager.moveItem(at: stagingURL, to: targetURL)
    }

    func emitProgress(
        model: InstalledAIModel,
        phase: AIModelInstallStatus,
        bytes: Int64,
        totalBytes: Int64?,
        fraction: Double,
        message: String,
        onProgress: @Sendable (ModelDownloadProgress) -> Void
    ) {
        updateStatus(modelId: model.modelId, status: phase, localRelPath: model.localRelPath)
        onProgress(ModelDownloadProgress(
            modelId: model.modelId,
            phase: phase,
            bytesDownloaded: bytes,
            totalBytes: totalBytes,
            fractionCompleted: fraction,
            message: message
        ))
    }

    func updateStatus(modelId: String, status: AIModelInstallStatus, localRelPath: String?) {
        guard var current = modelsById[modelId] else { return }
        current.status = status
        current.localRelPath = localRelPath
        modelsById[modelId] = current
    }

    func validatedPinnedSource(for model: InstalledAIModel) throws -> (URL, String) {
        guard let rawUrl = model.downloadSourceUrl,
              let url = URL(string: rawUrl),
              url.scheme?.lowercased() == "https",
              url.host?.lowercased() == "huggingface.co",
              url.query == nil,
              url.fragment == nil,
              let sha = model.expectedSha256,
              ModelCatalog.isValidSha256Hex(sha) else {
            throw AIError.untrustedModelSource
        }
        return (url, sha)
    }

    func pinnedModel(matching url: URL) -> InstalledAIModel? {
        guard url.scheme?.lowercased() == "https",
              url.host?.lowercased() == "huggingface.co",
              url.query == nil,
              url.fragment == nil else {
            return nil
        }
        let target = url.absoluteString
        return catalogOrder.compactMap { modelsById[$0] }.first(where: { $0.downloadSourceUrl == target })
    }

    func ensureSufficientDiskSpace(for model: InstalledAIModel) throws {
        let requiredMb = max(0, model.estimatedDownloadMb) * 2
        let requiredBytes = Int64(requiredMb) * Self.bytesPerMb
        let availableBytes = try availableDiskSpaceProvider(storagePaths.modelsDir)
        guard availableBytes >= requiredBytes else {
            let availableMb = Int(max(0, availableBytes) / Self.bytesPerMb)
            throw AIError.insufficientDiskSpace(requiredMb: requiredMb, availableMb: availableMb)
        }
    }

    func ensureModelDirectories() throws {
        try FileManager.default.createDirectory(at: storagePaths.modelsDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: storagePaths.aiTempDir, withIntermediateDirectories: true)
    }

    func safeModelFileName(for model: InstalledAIModel, remoteURL: URL) -> String {
        Self.safeModelFileName(for: model, remoteURL: remoteURL)
    }

    static func safeModelFileName(for model: InstalledAIModel, remoteURL: URL) -> String {
        let ext = remoteURL.pathExtension
        let safeExt = ext.isEmpty ? "bin" : ext.filter { $0.isLetter || $0.isNumber }
        let extSuffix = safeExt.isEmpty ? "bin" : safeExt
        return "\(model.modelId).\(extSuffix)"
    }

    static func reconcileWithDisk(_ model: InstalledAIModel, storagePaths: StoragePaths) -> InstalledAIModel {
        guard model.status != .corrupted,
              let rawURL = model.downloadSourceUrl,
              let remoteURL = URL(string: rawURL) else {
            return model
        }
        let fileName = safeModelFileName(for: model, remoteURL: remoteURL)
        guard let candidate = try? IDValidator.safeChildURL(parent: storagePaths.modelsDir, childName: fileName) else {
            return model
        }
        var updated = model
        if FileManager.default.fileExists(atPath: candidate.path) {
            updated.localRelPath = fileName
            updated.status = .ready
        } else if updated.status == .ready {
            updated.localRelPath = nil
            updated.status = updated.category == .upscale2D ? .notInstalled : .phase2Planned
        }
        return updated
    }
}
