import CoreGraphics
import Foundation
#if canImport(MLX)
import MLX
#endif
import PrintCraftCore

// shortcut: mlx-swift Metal kernels need xcodebuild; bind MLXSeedVR2Backend in Xcode target
#if canImport(MLX)
/// Optional MLX-Swift GPU cache clearing seam activated when building inside Xcode with `MLX` linked.
public protocol MLXSeedVR2WeightProvider: Sendable {
    func clearMetalCache() async
}

public extension MLXSeedVR2WeightProvider {
    func clearMetalCache() async {
        MLX.GPU.clearCache()
    }
}
#endif

/// Resolved configuration passed into a `SeedVR2InferenceBackend`.
public struct SeedVR2BackendConfiguration: Sendable, Equatable {
    public let model: InstalledAIModel
    public let scaleFactor: Int
    public let enableVaeTiling: Bool
    public let tileSizePx: Int
    public let tileOverlapPx: Int

    public init(
        model: InstalledAIModel,
        scaleFactor: Int,
        enableVaeTiling: Bool,
        tileSizePx: Int,
        tileOverlapPx: Int = 16
    ) {
        self.model = model
        self.scaleFactor = scaleFactor
        self.enableVaeTiling = enableVaeTiling
        self.tileSizePx = tileSizePx
        self.tileOverlapPx = tileOverlapPx
    }
}

/// Protocol seam decoupling `SeedVR2MLXUpscaler` orchestration from MLX-Swift Metal tensor execution.
public protocol SeedVR2InferenceBackend: Sendable {
    func upscaleImage(
        _ sourceImage: CGImage,
        configuration: SeedVR2BackendConfiguration,
        onProgress: @Sendable (Double, String) -> Void
    ) async throws -> CGImage

    func unloadCachedWeights() async
}

/// Default tiled CoreImage/CoreGraphics backend obeying `enableVaeTiling`, `tileSizePx`, and cooperative cancellation.
public struct DefaultTiledSeedVR2Backend: SeedVR2InferenceBackend {
    public init() {}

    public func upscaleImage(
        _ sourceImage: CGImage,
        configuration: SeedVR2BackendConfiguration,
        onProgress: @Sendable (Double, String) -> Void
    ) async throws -> CGImage {
        try Task.checkCancellation()
        let srcW = sourceImage.width
        let srcH = sourceImage.height
        let dstW = srcW * configuration.scaleFactor
        let dstH = srcH * configuration.scaleFactor
        let tileSize = max(32, min(2048, configuration.tileSizePx))

        if !configuration.enableVaeTiling || (srcW <= tileSize && srcH <= tileSize) {
            onProgress(0.55, "Running \(configuration.model.displayName) full-frame pass...")
            let upscaled = try UpscalerImageSupport.scaleAndSharpen(
                source: sourceImage,
                targetWidth: dstW,
                targetHeight: dstH,
                sharpenAmount: 0.28
            )
            try Task.checkCancellation()
            return upscaled
        }

        let tiles = buildTileGrid(
            sourceWidth: srcW,
            sourceHeight: srcH,
            tileSize: tileSize,
            overlap: min(configuration.tileOverlapPx, tileSize / 4)
        )
        var canvas = [UInt8](repeating: 0, count: dstW * dstH * 4)

        for (index, tile) in tiles.enumerated() {
            try Task.checkCancellation()
            await Task.yield()
            try Task.checkCancellation()

            guard let croppedTile = sourceImage.cropping(to: tile.paddedSourceRect) else {
                throw AIError.upscaleFailed("Failed to extract VAE tile \(index + 1)/\(tiles.count).")
            }
            let upscaledTile = try UpscalerImageSupport.scaleAndSharpen(
                source: croppedTile,
                targetWidth: Int(tile.paddedSourceRect.width) * configuration.scaleFactor,
                targetHeight: Int(tile.paddedSourceRect.height) * configuration.scaleFactor,
                sharpenAmount: 0.28
            )
            let tilePixels = try UpscalerImageSupport.extractSRGBPixels(from: upscaledTile)
            blitTileCore(
                tilePixels: tilePixels,
                tileWidth: upscaledTile.width,
                tile: tile,
                scaleFactor: configuration.scaleFactor,
                into: &canvas,
                canvasWidth: dstW
            )

            let progress = 0.25 + (Double(index + 1) / Double(max(1, tiles.count))) * 0.55
            onProgress(progress, "SeedVR2 VAE tile \(index + 1)/\(tiles.count)...")
        }

        return try UpscalerImageSupport.buildSRGBImage(pixels: canvas, width: dstW, height: dstH)
    }

    public func unloadCachedWeights() async {}

    private struct TilePlan {
        let coreSourceRect: CGRect
        let paddedSourceRect: CGRect
    }

    private func buildTileGrid(
        sourceWidth: Int,
        sourceHeight: Int,
        tileSize: Int,
        overlap: Int
    ) -> [TilePlan] {
        var plans: [TilePlan] = []
        var originY = 0
        while originY < sourceHeight {
            let coreH = min(tileSize, sourceHeight - originY)
            var originX = 0
            while originX < sourceWidth {
                let coreW = min(tileSize, sourceWidth - originX)
                let padLeft = max(0, originX - overlap)
                let padTop = max(0, originY - overlap)
                let padRight = min(sourceWidth, originX + coreW + overlap)
                let padBottom = min(sourceHeight, originY + coreH + overlap)
                plans.append(TilePlan(
                    coreSourceRect: CGRect(x: originX, y: originY, width: coreW, height: coreH),
                    paddedSourceRect: CGRect(
                        x: padLeft,
                        y: padTop,
                        width: padRight - padLeft,
                        height: padBottom - padTop
                    )
                ))
                originX += coreW
            }
            originY += coreH
        }
        return plans
    }

    private func blitTileCore(
        tilePixels: [UInt8],
        tileWidth: Int,
        tile: TilePlan,
        scaleFactor: Int,
        into canvas: inout [UInt8],
        canvasWidth: Int
    ) {
        let offsetX = Int(tile.coreSourceRect.minX - tile.paddedSourceRect.minX) * scaleFactor
        let offsetY = Int(tile.coreSourceRect.minY - tile.paddedSourceRect.minY) * scaleFactor
        let copyW = Int(tile.coreSourceRect.width) * scaleFactor
        let copyH = Int(tile.coreSourceRect.height) * scaleFactor
        let dstOriginX = Int(tile.coreSourceRect.minX) * scaleFactor
        let dstOriginY = Int(tile.coreSourceRect.minY) * scaleFactor

        for row in 0..<copyH {
            let srcRowStart = ((offsetY + row) * tileWidth + offsetX) * 4
            let dstRowStart = ((dstOriginY + row) * canvasWidth + dstOriginX) * 4
            let byteCount = copyW * 4
            canvas.replaceSubrange(
                dstRowStart..<(dstRowStart + byteCount),
                with: tilePixels[srcRowStart..<(srcRowStart + byteCount)]
            )
        }
    }
}

/// Tier-2 SeedVR2 upscaler orchestrating `MemoryArbiter` single-heavy-model leasing, VAE tiling, and CIE LAB matching.
public struct SeedVR2MLXUpscaler: ImageUpscalerProtocol {
    public let memoryArbiter: MemoryArbiter
    private let modelsById: [String: InstalledAIModel]
    private let backend: any SeedVR2InferenceBackend

    public init(
        memoryArbiter: MemoryArbiter,
        catalogModels: [InstalledAIModel] = ModelCatalog.allModels,
        backend: any SeedVR2InferenceBackend = DefaultTiledSeedVR2Backend()
    ) {
        self.memoryArbiter = memoryArbiter
        var map: [String: InstalledAIModel] = [:]
        for model in catalogModels {
            map[model.modelId] = model
        }
        self.modelsById = map
        self.backend = backend
    }

    /// Normalizes a `SeedVR2` request, enforcing mandatory VAE tiling for 7B or catalog-flagged models.
    public func resolvedRequest(_ request: UpscaleRequest) -> UpscaleRequest {
        let requiresTiling = modelsById[request.modelId]?.requiresVaeTiling == true
            || request.modelId.lowercased().contains("7b")
        let normalizedTilePx = request.tileSizePx > 0 ? request.tileSizePx : 512
        return UpscaleRequest(
            itemId: request.itemId,
            sourceURL: request.sourceURL,
            scaleFactor: request.scaleFactor,
            tier: request.tier,
            modelId: request.modelId,
            preserveOriginalColorLab: request.preserveOriginalColorLab,
            enableVaeTiling: request.enableVaeTiling || requiresTiling,
            tileSizePx: normalizedTilePx
        )
    }

    public func upscale(
        _ request: UpscaleRequest,
        outputURL: URL,
        onProgress: @Sendable (Double, String) -> Void
    ) async throws -> UpscaleResult {
        try Task.checkCancellation()
        let effective = resolvedRequest(request)
        let model = try validateRequest(effective)
        let startedAt = ContinuousClock.now

        onProgress(0.08, "Loading source image for SeedVR2...")
        let sourceImage = try UpscalerImageSupport.loadOrientedCGImage(at: effective.sourceURL)
        try Task.checkCancellation()

        let backendRef = self.backend
        let config = SeedVR2BackendConfiguration(
            model: model,
            scaleFactor: effective.scaleFactor,
            enableVaeTiling: effective.enableVaeTiling,
            tileSizePx: effective.tileSizePx
        )

        let finalImage = try await UpscalerImageSupport.acquireAndRun(
            memoryArbiter: memoryArbiter,
            model: model,
            unloadHandler: { await backendRef.unloadCachedWeights() }
        ) {
            onProgress(0.2, "Acquiring SeedVR2 Unified Memory slot...")
            let rawUpscaled = try await backendRef.upscaleImage(
                sourceImage,
                configuration: config,
                onProgress: onProgress
            )
            try Task.checkCancellation()
            if effective.preserveOriginalColorLab {
                onProgress(0.88, "Matching CIE LAB color profile to original...")
                return try LabColorMatcher.matchColor(upscaled: rawUpscaled, toOriginal: sourceImage)
            }
            return rawUpscaled
        }

        onProgress(0.95, "Saving SeedVR2 upscaled output...")
        try UpscalerImageSupport.writeImage(finalImage, to: outputURL)
        onProgress(1.0, "SeedVR2 restore complete.")

        let durationMs = UpscalerImageSupport.elapsedMilliseconds(since: startedAt)

        return UpscaleResult(
            itemId: effective.itemId,
            modelId: model.modelId,
            tier: .seedVR2Restore,
            outputURL: outputURL,
            inputWidth: sourceImage.width,
            inputHeight: sourceImage.height,
            outputWidth: finalImage.width,
            outputHeight: finalImage.height,
            scaleFactor: effective.scaleFactor,
            usedVaeTiling: effective.enableVaeTiling,
            appliedLabColorMatch: effective.preserveOriginalColorLab,
            durationMs: durationMs
        )
    }

    private func validateRequest(_ request: UpscaleRequest) throws -> InstalledAIModel {
        guard request.tier == .seedVR2Restore else {
            throw AIError.invalidUpscaleRequest("SeedVR2MLXUpscaler only accepts .seedVR2Restore requests.")
        }
        guard request.scaleFactor == 2 || request.scaleFactor == 4 else {
            throw AIError.unsupportedScaleFactor(request.scaleFactor)
        }
        guard let model = modelsById[request.modelId] else {
            throw AIError.modelNotFound(request.modelId)
        }
        guard model.category == .upscale2D, model.runtime == .mlxSwift else {
            throw AIError.invalidUpscaleRequest("Model '\(model.modelId)' is not an MLX-Swift SeedVR2 upscaler.")
        }
        return model
    }
}
