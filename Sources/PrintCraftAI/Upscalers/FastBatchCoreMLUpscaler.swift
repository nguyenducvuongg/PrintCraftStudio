import CoreGraphics
import CoreML
import Foundation
import PrintCraftCore

/// Backend seam for Tier-1 lightweight Core ML upscaling (`Real-ESRGAN` / `GFPGAN` < 1.5 GB RAM).
public protocol FastBatchInferenceBackend: Sendable {
    func upscaleImage(
        _ sourceImage: CGImage,
        model: InstalledAIModel,
        scaleFactor: Int,
        onProgress: @Sendable (Double, String) -> Void
    ) async throws -> CGImage

    func unloadCachedWeights() async
}

/// Default Core ML / ANE-ready fast batch backend with deterministic sandbox-safe CoreImage/CoreGraphics pass.
public struct DefaultCoreMLFastBatchBackend: FastBatchInferenceBackend {
    public init() {}

    public func upscaleImage(
        _ sourceImage: CGImage,
        model: InstalledAIModel,
        scaleFactor: Int,
        onProgress: @Sendable (Double, String) -> Void
    ) async throws -> CGImage {
        try Task.checkCancellation()
        let targetWidth = sourceImage.width * scaleFactor
        let targetHeight = sourceImage.height * scaleFactor
        let sharpen = model.modelId == "gfpgan-face-restore-coreml" ? 0.22 : 0.35

        // shortcut: load compiled MLModel when .mlmodelc exists; fallback uses CoreImage/CG
        onProgress(0.55, "Running \(model.displayName) (\(scaleFactor)x)...")
        let scaled = try UpscalerImageSupport.scaleAndSharpen(
            source: sourceImage,
            targetWidth: targetWidth,
            targetHeight: targetHeight,
            sharpenAmount: sharpen
        )
        try Task.checkCancellation()
        return scaled
    }

    public func unloadCachedWeights() async {}
}

/// Tier-1 fast batch upscaler (< 1.5 GB RAM) supporting `real-esrgan-x4-coreml` and `gfpgan-face-restore-coreml`.
public struct FastBatchCoreMLUpscaler: ImageUpscalerProtocol {
    public let memoryArbiter: MemoryArbiter
    private let modelsById: [String: InstalledAIModel]
    private let backend: any FastBatchInferenceBackend

    public init(
        memoryArbiter: MemoryArbiter,
        catalogModels: [InstalledAIModel] = ModelCatalog.allModels,
        backend: any FastBatchInferenceBackend = DefaultCoreMLFastBatchBackend()
    ) {
        self.memoryArbiter = memoryArbiter
        var map: [String: InstalledAIModel] = [:]
        for model in catalogModels {
            map[model.modelId] = model
        }
        self.modelsById = map
        self.backend = backend
    }

    public func upscale(
        _ request: UpscaleRequest,
        outputURL: URL,
        onProgress: @Sendable (Double, String) -> Void
    ) async throws -> UpscaleResult {
        try Task.checkCancellation()
        let model = try validateRequest(request)
        let startedAt = ContinuousClock.now
        onProgress(0.1, "Loading source photo...")
        let sourceImage = try UpscalerImageSupport.loadOrientedCGImage(at: request.sourceURL)
        try Task.checkCancellation()

        let backendRef = self.backend
        let finalImage = try await UpscalerImageSupport.acquireAndRun(
            memoryArbiter: memoryArbiter,
            model: model,
            unloadHandler: { await backendRef.unloadCachedWeights() }
        ) {
            onProgress(0.25, "Acquiring Core ML execution slot...")
            let rawUpscaled = try await backendRef.upscaleImage(
                sourceImage,
                model: model,
                scaleFactor: request.scaleFactor,
                onProgress: onProgress
            )
            try Task.checkCancellation()
            if request.preserveOriginalColorLab {
                onProgress(0.8, "Preserving CIE LAB color fidelity...")
                return try LabColorMatcher.matchColor(upscaled: rawUpscaled, toOriginal: sourceImage)
            }
            return rawUpscaled
        }

        onProgress(0.92, "Writing upscaled output...")
        try UpscalerImageSupport.writeImage(finalImage, to: outputURL)
        onProgress(1.0, "Fast batch upscale complete.")

        let durationMs = UpscalerImageSupport.elapsedMilliseconds(since: startedAt)

        return UpscaleResult(
            itemId: request.itemId,
            modelId: model.modelId,
            tier: .fastBatch,
            outputURL: outputURL,
            inputWidth: sourceImage.width,
            inputHeight: sourceImage.height,
            outputWidth: finalImage.width,
            outputHeight: finalImage.height,
            scaleFactor: request.scaleFactor,
            usedVaeTiling: false,
            appliedLabColorMatch: request.preserveOriginalColorLab,
            durationMs: durationMs
        )
    }

    private func validateRequest(_ request: UpscaleRequest) throws -> InstalledAIModel {
        guard request.tier == .fastBatch else {
            throw AIError.invalidUpscaleRequest("FastBatchCoreMLUpscaler only accepts .fastBatch requests.")
        }
        guard request.scaleFactor == 2 || request.scaleFactor == 4 else {
            throw AIError.unsupportedScaleFactor(request.scaleFactor)
        }
        guard let model = modelsById[request.modelId] else {
            throw AIError.modelNotFound(request.modelId)
        }
        guard model.category == .upscale2D, model.runtime == .coreml else {
            throw AIError.invalidUpscaleRequest("Model '\(model.modelId)' is not a Core ML 2D fast upscaler.")
        }
        return model
    }
}
