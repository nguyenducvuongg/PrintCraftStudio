import Foundation
import PrintCraftCore

/// Errors thrown by the local AI Model Hub, MemoryArbiter integration, and upscaling pipelines.
public enum AIError: Error, Sendable, Equatable, LocalizedError {
    case untrustedModelSource
    case checksumMismatch
    case insufficientDiskSpace(requiredMb: Int, availableMb: Int)
    case modelNotFound(String)
    case modelNotInstalled(String)
    case modelCorrupted(String)
    case modelBusy
    case exceedsSafeMemoryBudget
    case downloadFailed(String)
    case fileSystemError(String)
    case invalidUpscaleRequest(String)
    case unsupportedScaleFactor(Int)
    case unreadableSourceImage(URL)
    case upscaleFailed(String)

    public var errorDescription: String? {
        switch self {
        case .untrustedModelSource:
            return "Download URL does not match any pinned entry in the trusted Model Catalog."
        case .checksumMismatch:
            return "Downloaded model SHA-256 checksum mismatch; corrupted artifact removed."
        case .insufficientDiskSpace(let requiredMb, let availableMb):
            return "Insufficient free disk space: need \(requiredMb) MB, available \(availableMb) MB."
        case .modelNotFound(let modelId):
            return "AI model '\(modelId)' was not found in the Model Catalog."
        case .modelNotInstalled(let modelId):
            return "AI model '\(modelId)' is not installed locally."
        case .modelCorrupted(let modelId):
            return "AI model '\(modelId)' failed integrity verification and is marked corrupted."
        case .modelBusy:
            return "Another heavy AI model is currently executing on Unified Memory."
        case .exceedsSafeMemoryBudget:
            return "Requested AI model exceeds safe Unified Memory budget."
        case .downloadFailed(let reason):
            return "AI model download failed: \(reason)"
        case .fileSystemError(let reason):
            return "AI model storage operation failed: \(reason)"
        case .invalidUpscaleRequest(let reason):
            return "Invalid upscale request: \(reason)"
        case .unsupportedScaleFactor(let factor):
            return "Unsupported upscale factor \(factor)x; only 2x and 4x are supported."
        case .unreadableSourceImage(let url):
            return "Unable to read source image for upscaling at '\(url.path)'."
        case .upscaleFailed(let reason):
            return "Image upscaling failed: \(reason)"
        }
    }
}

/// Supported local AI upscaling execution tiers.
public enum UpscaleTier: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case fastBatch = "fast_batch"
    case seedVR2Restore = "seedvr2_restore"
}

/// Request parameters for two-tier local image upscaling.
public struct UpscaleRequest: Sendable, Codable, Equatable, Hashable {
    public let itemId: String
    public let sourceURL: URL
    public let scaleFactor: Int
    public let tier: UpscaleTier
    public let modelId: String
    public let preserveOriginalColorLab: Bool
    public let enableVaeTiling: Bool
    public let tileSizePx: Int

    public init(
        itemId: String,
        sourceURL: URL,
        scaleFactor: Int = 2,
        tier: UpscaleTier,
        modelId: String,
        preserveOriginalColorLab: Bool = true,
        enableVaeTiling: Bool = false,
        tileSizePx: Int = 512
    ) {
        self.itemId = itemId
        self.sourceURL = sourceURL
        self.scaleFactor = scaleFactor
        self.tier = tier
        self.modelId = modelId
        self.preserveOriginalColorLab = preserveOriginalColorLab
        self.enableVaeTiling = enableVaeTiling
        self.tileSizePx = tileSizePx
    }
}

/// Completed upscale artifact metadata returned by `ImageUpscalerProtocol`.
public struct UpscaleResult: Sendable, Codable, Equatable, Hashable {
    public let itemId: String
    public let modelId: String
    public let tier: UpscaleTier
    public let outputURL: URL
    public let inputWidth: Int
    public let inputHeight: Int
    public let outputWidth: Int
    public let outputHeight: Int
    public let scaleFactor: Int
    public let usedVaeTiling: Bool
    public let appliedLabColorMatch: Bool
    public let durationMs: Double

    public init(
        itemId: String,
        modelId: String,
        tier: UpscaleTier,
        outputURL: URL,
        inputWidth: Int,
        inputHeight: Int,
        outputWidth: Int,
        outputHeight: Int,
        scaleFactor: Int,
        usedVaeTiling: Bool,
        appliedLabColorMatch: Bool,
        durationMs: Double
    ) {
        self.itemId = itemId
        self.modelId = modelId
        self.tier = tier
        self.outputURL = outputURL
        self.inputWidth = inputWidth
        self.inputHeight = inputHeight
        self.outputWidth = outputWidth
        self.outputHeight = outputHeight
        self.scaleFactor = scaleFactor
        self.usedVaeTiling = usedVaeTiling
        self.appliedLabColorMatch = appliedLabColorMatch
        self.durationMs = durationMs
    }
}

/// Contract defined in `AIEnhancementContract.md` for local 2D image upscaling.
public protocol ImageUpscalerProtocol: Sendable {
    func upscale(
        _ request: UpscaleRequest,
        outputURL: URL,
        onProgress: @Sendable (Double, String) -> Void
    ) async throws -> UpscaleResult
}

/// Progress snapshot emitted during model download and SHA-256 verification.
public struct ModelDownloadProgress: Sendable, Codable, Equatable, Hashable {
    public let modelId: String
    public let phase: AIModelInstallStatus
    public let bytesDownloaded: Int64
    public let totalBytes: Int64?
    public let fractionCompleted: Double
    public let message: String

    public init(
        modelId: String,
        phase: AIModelInstallStatus,
        bytesDownloaded: Int64,
        totalBytes: Int64?,
        fractionCompleted: Double,
        message: String
    ) {
        self.modelId = modelId
        self.phase = phase
        self.bytesDownloaded = max(0, bytesDownloaded)
        self.totalBytes = totalBytes
        self.fractionCompleted = min(1.0, max(0.0, fractionCompleted))
        self.message = message
    }
}

/// Contract defined in `AIEnhancementContract.md` for cataloged, SHA-256 verified model management.
public protocol AIModelHubProtocol: Sendable {
    func catalog() async -> [InstalledAIModel]
    func downloadModel(
        modelId: String,
        onProgress: @Sendable (ModelDownloadProgress) -> Void
    ) async throws -> InstalledAIModel
    func deleteModel(modelId: String) async throws
    func verifyModelIntegrity(modelId: String) async throws -> Bool
}
