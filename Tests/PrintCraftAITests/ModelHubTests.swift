import CryptoKit
import Foundation
@testable import PrintCraftAI
@testable import PrintCraftCore
import Synchronization
import Testing

@Test func downloaderRejectsChecksumMismatchAndUnpinnedUrls() async throws {
    let paths = StoragePaths.temporaryFixture()
    defer { try? FileManager.default.removeItem(at: paths.rootDirectory) }

    let downloader = Sha256VerifiedDownloader(storagePaths: paths)
    let untrustedURL = try #require(URL(string: "https://example.com/evil.bin"))
    await #expect(throws: AIError.untrustedModelSource) {
        _ = try await downloader.downloadCustomURL(untrustedURL)
    }

    let badFile = try TestImageFixture.tempFile(data: Data("bad".utf8))
    defer { try? FileManager.default.removeItem(at: badFile.deletingLastPathComponent()) }
    await #expect(throws: AIError.checksumMismatch) {
        try await downloader.verifyFile(at: badFile, expectedSha256: String(repeating: "a", count: 64))
    }
}

@Test func modelCatalogListsAllPinned2DAnd3DOpenSourceModels() {
    let models = ModelCatalog.allModels
    let ids = Set(models.map(\.modelId))
    let expectedIds: [String] = [
        "real-esrgan-x4-coreml",
        "gfpgan-face-restore-coreml",
        "seedvr2-3b-mlx-int8",
        "seedvr2-3b-mlx-fp16",
        "seedvr2-7b-q4",
        "birefnet-bg-remove",
        "hunyuan3d-2mini-turbo",
        "hunyuan3d-2mv-turbo",
        "triposr",
        "triposg",
        "pixal3d-mlx",
        "trellis-512-mlx"
    ]
    for expectedId in expectedIds {
        #expect(ids.contains(expectedId))
    }

    #expect(ModelCatalog.recommended2DUpscalerId == "seedvr2-3b-mlx-int8")
    #expect(ModelCatalog.model(withId: "seedvr2-7b-q4")?.requiresVaeTiling == true)
    #expect(ModelCatalog.model(withId: "real-esrgan-x4-coreml")?.estimatedPeakRamGb ?? 99.0 < 1.5)
    #expect(ModelCatalog.model(withId: "gfpgan-face-restore-coreml")?.estimatedPeakRamGb ?? 99.0 < 1.5)

    for model in models {
        let urlString = model.downloadSourceUrl ?? ""
        #expect(urlString.hasPrefix("https://huggingface.co/"))
        let url = URL(string: urlString)
        #expect(url != nil)
        if let url {
            #expect(ModelCatalog.isPinnedSourceURL(url))
        }
        let sha = model.expectedSha256 ?? ""
        #expect(ModelCatalog.isValidSha256Hex(sha))
    }
}

@Test func downloaderEnforcesTwoXDiskSpaceGuardBeforeTransfer() async throws {
    let paths = StoragePaths.temporaryFixture()
    defer { try? FileManager.default.removeItem(at: paths.rootDirectory) }

    let pinnedURL = try #require(
        URL(string: "https://huggingface.co/printcraft/test/resolve/0123456789abcdef0123456789abcdef01234567/model.bin")
    )
    let payload = Data("valid-model-weights".utf8)
    let shaHex = sha256Hex(of: payload)
    let testModel = InstalledAIModel(
        modelId: "test-disk-guard",
        displayName: "Disk Guard Test",
        category: .upscale2D,
        runtime: .mlxSwift,
        downloadSourceUrl: pinnedURL.absoluteString,
        expectedSha256: shaHex,
        estimatedDownloadMb: 500,
        estimatedPeakRamGb: 4.0
    )

    let recorder = TransferCallRecorder()
    let transferClient = MockModelTransferClient(payloadByURL: [pinnedURL: payload], recorder: recorder)
    let downloader = Sha256VerifiedDownloader(
        storagePaths: paths,
        catalogModels: [testModel],
        transferClient: transferClient,
        availableDiskSpaceProvider: { _ in
            // 900 MiB < 2 * 500 MiB required
            900 * Sha256VerifiedDownloader.bytesPerMb
        }
    )

    await #expect(throws: AIError.insufficientDiskSpace(requiredMb: 1_000, availableMb: 900)) {
        _ = try await downloader.downloadModel(modelId: "test-disk-guard") { _ in }
    }
    #expect(await recorder.requestedURLs.isEmpty)
}

@Test func downloaderVerifiesSha256DetectsCorruptionAndDeletesCleanly() async throws {
    let paths = StoragePaths.temporaryFixture()
    defer { try? FileManager.default.removeItem(at: paths.rootDirectory) }

    let validURL = try #require(
        URL(string: "https://huggingface.co/printcraft/test/resolve/1111111111111111111111111111111111111111/good.bin")
    )
    let corruptURL = try #require(
        URL(string: "https://huggingface.co/printcraft/test/resolve/2222222222222222222222222222222222222222/bad.bin")
    )
    let validPayload = Data("seedvr2-3b-int8-verified-weights-payload".utf8)
    let validSha = sha256Hex(of: validPayload)

    let goodModel = InstalledAIModel(
        modelId: "good-model",
        displayName: "Good Model",
        category: .upscale2D,
        runtime: .mlxSwift,
        downloadSourceUrl: validURL.absoluteString,
        expectedSha256: validSha,
        estimatedDownloadMb: 10,
        estimatedPeakRamGb: 8.5
    )
    let badModel = InstalledAIModel(
        modelId: "bad-model",
        displayName: "Bad Model",
        category: .upscale2D,
        runtime: .mlxSwift,
        downloadSourceUrl: corruptURL.absoluteString,
        expectedSha256: String(repeating: "f", count: 64),
        estimatedDownloadMb: 10,
        estimatedPeakRamGb: 8.5
    )

    let transferClient = MockModelTransferClient(payloadByURL: [
        validURL: validPayload,
        corruptURL: Data("tampered-weights".utf8)
    ])
    let downloader = Sha256VerifiedDownloader(
        storagePaths: paths,
        catalogModels: [goodModel, badModel],
        transferClient: transferClient,
        availableDiskSpaceProvider: { _ in 1_000 * Sha256VerifiedDownloader.bytesPerMb }
    )

    let progressTracker = ProgressPhaseTracker()
    let installed = try await downloader.downloadModel(modelId: "good-model") { event in
        progressTracker.record(event.phase)
    }
    let phases = progressTracker.snapshot()
    #expect(phases.first == .downloading)
    #expect(phases.contains(.verifying))
    #expect(phases.last == .ready)
    #expect(installed.status == .ready)
    let relPath = try #require(installed.localRelPath)
    let savedURL = try IDValidator.safeChildURL(parent: paths.modelsDir, childName: relPath)
    #expect(FileManager.default.fileExists(atPath: savedURL.path))
    #expect(try await downloader.verifyModelIntegrity(modelId: "good-model") == true)

    // Tampering with local file fails integrity check and marks model .corrupted.
    try Data("corrupted-on-disk".utf8).write(to: savedURL, options: .atomic)
    #expect(try await downloader.verifyModelIntegrity(modelId: "good-model") == false)
    let catalogAfterTamper = await downloader.catalog()
    #expect(catalogAfterTamper.first(where: { $0.modelId == "good-model" })?.status == .corrupted)

    // Delete removes file and resets status to .notInstalled.
    try await downloader.deleteModel(modelId: "good-model")
    #expect(!FileManager.default.fileExists(atPath: savedURL.path))
    let catalogAfterDelete = await downloader.catalog()
    let resetModel = catalogAfterDelete.first(where: { $0.modelId == "good-model" })
    #expect(resetModel?.status == .notInstalled)
    #expect(resetModel?.localRelPath == nil)

    // Corrupted download deletes staging/target artifact, sets .corrupted, and throws AIError.checksumMismatch.
    await #expect(throws: AIError.checksumMismatch) {
        _ = try await downloader.downloadModel(modelId: "bad-model") { _ in }
    }
    let catalogAfterBadDownload = await downloader.catalog()
    #expect(catalogAfterBadDownload.first(where: { $0.modelId == "bad-model" })?.status == .corrupted)
    let remainingFiles = try FileManager.default.contentsOfDirectory(atPath: paths.modelsDir.path)
    #expect(remainingFiles.isEmpty)

    // Pinned custom URL succeeds when it matches the catalog.
    let viaPinnedURL = try await downloader.downloadCustomURL(validURL)
    #expect(viaPinnedURL.status == .ready)

    // Unpinned Hugging Face URLs and unknown model IDs are rejected.
    let unpinnedHfURL = try #require(
        URL(string: "https://huggingface.co/untrusted/repo/resolve/main/evil.safetensors")
    )
    await #expect(throws: AIError.untrustedModelSource) {
        _ = try await downloader.downloadCustomURL(unpinnedHfURL)
    }
    await #expect(throws: AIError.modelNotFound("missing-model")) {
        _ = try await downloader.downloadModel(modelId: "missing-model") { _ in }
    }
}

@Test func downloaderRejectsPathTraversalModelIdentifiers() async throws {
    let paths = StoragePaths.temporaryFixture()
    defer { try? FileManager.default.removeItem(at: paths.rootDirectory) }

    let pinnedURL = try #require(
        URL(string: "https://huggingface.co/printcraft/test/resolve/3333333333333333333333333333333333333333/safe.bin")
    )
    let payload = Data("safe".utf8)
    let traversalModel = InstalledAIModel(
        modelId: "../evil",
        displayName: "Traversal Attempt",
        category: .upscale2D,
        runtime: .mlxSwift,
        downloadSourceUrl: pinnedURL.absoluteString,
        expectedSha256: sha256Hex(of: payload),
        estimatedDownloadMb: 1,
        estimatedPeakRamGb: 1.0
    )
    let downloader = Sha256VerifiedDownloader(
        storagePaths: paths,
        catalogModels: [traversalModel],
        transferClient: MockModelTransferClient(payloadByURL: [pinnedURL: payload]),
        availableDiskSpaceProvider: { _ in 100 * Sha256VerifiedDownloader.bytesPerMb }
    )
    await #expect(throws: StorageSecurityError.pathTraversalDetected) {
        _ = try await downloader.downloadModel(modelId: "../evil") { _ in }
    }
}

@Test func downloaderReconcilesExistingModelFilesOnDiskAcrossRestart() async throws {
    let paths = StoragePaths.temporaryFixture()
    defer { try? FileManager.default.removeItem(at: paths.rootDirectory) }

    let pinnedURL = try #require(
        URL(string: "https://huggingface.co/printcraft/test/resolve/4444444444444444444444444444444444444444/model.safetensors")
    )
    let payload = Data("persisted-weights".utf8)
    let model = InstalledAIModel(
        modelId: "persisted-test-model",
        displayName: "Persisted Test Model",
        category: .upscale2D,
        runtime: .mlxSwift,
        downloadSourceUrl: pinnedURL.absoluteString,
        expectedSha256: sha256Hex(of: payload),
        estimatedDownloadMb: 1,
        estimatedPeakRamGb: 4.0
    )

    let firstSession = Sha256VerifiedDownloader(
        storagePaths: paths,
        catalogModels: [model],
        transferClient: MockModelTransferClient(payloadByURL: [pinnedURL: payload]),
        availableDiskSpaceProvider: { _ in 100 * Sha256VerifiedDownloader.bytesPerMb }
    )
    let downloaded = try await firstSession.downloadModel(modelId: model.modelId) { _ in }
    #expect(downloaded.status == .ready)

    let restartedSession = Sha256VerifiedDownloader(
        storagePaths: paths,
        catalogModels: [model],
        transferClient: MockModelTransferClient(payloadByURL: [:]),
        availableDiskSpaceProvider: { _ in 100 * Sha256VerifiedDownloader.bytesPerMb }
    )
    let reconciled = try #require(await restartedSession.catalog().first(where: { $0.modelId == model.modelId }))
    #expect(reconciled.status == .ready)
    #expect(reconciled.localRelPath == "persisted-test-model.safetensors")
    #expect(try await restartedSession.verifyModelIntegrity(modelId: model.modelId))
}

private final class ProgressPhaseTracker: Sendable {
    private let phases = Mutex<[AIModelInstallStatus]>([])

    func record(_ phase: AIModelInstallStatus) {
        phases.withLock { $0.append(phase) }
    }

    func snapshot() -> [AIModelInstallStatus] {
        phases.withLock { $0 }
    }
}

private func sha256Hex(of data: Data) -> String {
    SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
}
