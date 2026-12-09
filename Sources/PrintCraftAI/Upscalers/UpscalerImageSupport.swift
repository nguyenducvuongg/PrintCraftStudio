import CoreGraphics
import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation
import ImageIO
import Metal
import PrintCraftCore
import UniformTypeIdentifiers

/// Shared image I/O, sandbox-safe CoreImage/CoreGraphics scaling, and MemoryArbiter lease helpers.
enum UpscalerImageSupport {
    private static let sharedContext: CIContext = makeSharedContext()
    private static let canEvaluateCoreImage: Bool = probeCoreImage(sharedContext)

    static func acquireAndRun<Result: Sendable>(
        memoryArbiter: MemoryArbiter,
        model: InstalledAIModel,
        unloadHandler: @escaping @Sendable () async -> Void,
        operation: () async throws -> Result
    ) async throws -> Result {
        let lease: AIModelLease
        do {
            lease = try await memoryArbiter.acquireSlot(for: model, unloadHandler: unloadHandler)
        } catch let resourceError as AIResourceError {
            switch resourceError {
            case .modelBusy:
                throw AIError.modelBusy
            case .exceedsSafeMemoryBudget:
                throw AIError.exceedsSafeMemoryBudget
            }
        }

        do {
            let output = try await operation()
            await memoryArbiter.releaseSlot(lease)
            return output
        } catch {
            await memoryArbiter.releaseSlot(lease)
            throw error
        }
    }

    static func loadOrientedCGImage(at url: URL) throws -> CGImage {
        let sourceOpts = [kCGImageSourceShouldCache: false] as CFDictionary
        guard FileManager.default.fileExists(atPath: url.path),
              let source = CGImageSourceCreateWithURL(url as CFURL, sourceOpts),
              CGImageSourceGetCount(source) > 0,
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, sourceOpts) as? [CFString: Any],
              let pxW = props[kCGImagePropertyPixelWidth] as? Int,
              let pxH = props[kCGImagePropertyPixelHeight] as? Int,
              pxW > 0, pxH > 0 else {
            throw AIError.unreadableSourceImage(url)
        }
        let orientation = (props[kCGImagePropertyOrientation] as? Int) ?? 1
        if orientation == 1, let direct = CGImageSourceCreateImageAtIndex(source, 0, nil) {
            return direct
        }
        let thumbOpts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: max(pxW, pxH)
        ]
        guard let oriented = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbOpts as CFDictionary) else {
            throw AIError.unreadableSourceImage(url)
        }
        return oriented
    }

    static func scaleAndSharpen(
        source: CGImage,
        targetWidth: Int,
        targetHeight: Int,
        sharpenAmount: Double
    ) throws -> CGImage {
        guard targetWidth > 0, targetHeight > 0,
              let srgb = CGColorSpace(name: CGColorSpace.sRGB) else {
            throw AIError.upscaleFailed("Invalid target dimensions \(targetWidth)x\(targetHeight).")
        }

        if canEvaluateCoreImage,
           let ciScaled = scaleViaCoreImage(
            source: source,
            targetWidth: targetWidth,
            targetHeight: targetHeight,
            sharpenAmount: sharpenAmount,
            colorSpace: srgb
           ) {
            return ciScaled
        }

        // Sandbox/headless fallback when CoreImage Metal & XPC renderers are unavailable.
        return try scaleViaCoreGraphics(
            source: source,
            targetWidth: targetWidth,
            targetHeight: targetHeight,
            sharpenAmount: sharpenAmount,
            colorSpace: srgb
        )
    }

    static func extractSRGBPixels(from image: CGImage) throws -> [UInt8] {
        let width = image.width
        let height = image.height
        guard width > 0, height > 0,
              let srgb = CGColorSpace(name: CGColorSpace.sRGB) else {
            throw AIError.upscaleFailed("Invalid CGImage dimensions for pixel extraction.")
        }
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = pixels.withUnsafeMutableBytes { rawBuffer -> Bool in
            guard let base = rawBuffer.baseAddress,
                  let ctx = CGContext(
                      data: base,
                      width: width,
                      height: height,
                      bitsPerComponent: 8,
                      bytesPerRow: width * 4,
                      space: srgb,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                  ) else {
                return false
            }
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else {
            throw AIError.upscaleFailed("Failed to extract sRGB pixel buffer.")
        }
        return pixels
    }

    static func buildSRGBImage(pixels: [UInt8], width: Int, height: Int) throws -> CGImage {
        guard let srgb = CGColorSpace(name: CGColorSpace.sRGB) else {
            throw AIError.upscaleFailed("System sRGB color space unavailable.")
        }
        let data = Data(pixels)
        guard let provider = CGDataProvider(data: data as CFData),
              let image = CGImage(
                  width: width,
                  height: height,
                  bitsPerComponent: 8,
                  bitsPerPixel: 32,
                  bytesPerRow: width * 4,
                  space: srgb,
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider,
                  decode: nil,
                  shouldInterpolate: true,
                  intent: .perceptual
              ) else {
            throw AIError.upscaleFailed("Failed to construct output CGImage.")
        }
        return image
    }

    static func elapsedMilliseconds(since startedAt: ContinuousClock.Instant) -> Double {
        let elapsed = startedAt.duration(to: .now)
        return Double(elapsed.components.seconds) * 1_000.0
            + Double(elapsed.components.attoseconds) / 1e15
    }

    static func writeImage(_ image: CGImage, to outputURL: URL) throws {
        try FileManager.default.createDirectory(
            at: outputURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let utType = destinationUTType(for: outputURL)
        guard let dest = CGImageDestinationCreateWithURL(outputURL as CFURL, utType as CFString, 1, nil) else {
            throw AIError.fileSystemError("Unable to create image destination at '\(outputURL.path)'.")
        }
        let props: [CFString: Any]? = utType == UTType.png.identifier
            ? nil
            : [kCGImageDestinationLossyCompressionQuality: 0.94]
        CGImageDestinationAddImage(dest, image, props as CFDictionary?)
        guard CGImageDestinationFinalize(dest) else {
            throw AIError.fileSystemError("Failed to finalize upscaled image at '\(outputURL.path)'.")
        }
    }
}

private extension UpscalerImageSupport {
    static func makeSharedContext() -> CIContext {
        if let device = MTLCreateSystemDefaultDevice() {
            return CIContext(mtlDevice: device, options: [.cacheIntermediates: false])
        }
        return CIContext(options: [.useSoftwareRenderer: true, .cacheIntermediates: false])
    }

    static func probeCoreImage(_ context: CIContext) -> Bool {
        let probe = CIImage(color: CIColor.gray).cropped(to: CGRect(x: 0, y: 0, width: 2, height: 2))
        return context.createCGImage(probe, from: probe.extent) != nil
    }

    static func scaleViaCoreImage(
        source: CGImage,
        targetWidth: Int,
        targetHeight: Int,
        sharpenAmount: Double,
        colorSpace: CGColorSpace
    ) -> CGImage? {
        let ciSource = CIImage(cgImage: source)
        let lanczos = CIFilter.lanczosScaleTransform()
        lanczos.inputImage = ciSource
        lanczos.scale = Float(Double(targetHeight) / Double(max(1, source.height)))
        lanczos.aspectRatio = Float(
            (Double(targetWidth) / Double(targetHeight))
                / (Double(source.width) / Double(max(1, source.height)))
        )
        var working = lanczos.outputImage ?? ciSource
        if sharpenAmount > 0.0 {
            let unsharp = CIFilter.unsharpMask()
            unsharp.inputImage = working
            unsharp.radius = 1.1
            unsharp.intensity = Float(sharpenAmount)
            working = unsharp.outputImage ?? working
        }
        let bounds = CGRect(x: 0, y: 0, width: targetWidth, height: targetHeight)
        return sharedContext.createCGImage(
            working.cropped(to: bounds),
            from: bounds,
            format: .RGBA8,
            colorSpace: colorSpace
        )
    }

    static func scaleViaCoreGraphics(
        source: CGImage,
        targetWidth: Int,
        targetHeight: Int,
        sharpenAmount: Double,
        colorSpace: CGColorSpace
    ) throws -> CGImage {
        var pixels = [UInt8](repeating: 0, count: targetWidth * targetHeight * 4)
        let drawn = pixels.withUnsafeMutableBytes { rawBuffer -> Bool in
            guard let base = rawBuffer.baseAddress,
                  let ctx = CGContext(
                      data: base,
                      width: targetWidth,
                      height: targetHeight,
                      bitsPerComponent: 8,
                      bytesPerRow: targetWidth * 4,
                      space: colorSpace,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                  ) else {
                return false
            }
            ctx.interpolationQuality = .high
            ctx.draw(source, in: CGRect(x: 0, y: 0, width: targetWidth, height: targetHeight))
            return true
        }
        guard drawn else {
            throw AIError.upscaleFailed("CoreGraphics scaling failed for \(targetWidth)x\(targetHeight).")
        }
        if sharpenAmount > 0.0 && targetWidth >= 3 && targetHeight >= 3 {
            applyMildHighPassSharpen(pixels: &pixels, width: targetWidth, height: targetHeight, amount: sharpenAmount)
        }
        return try buildSRGBImage(pixels: pixels, width: targetWidth, height: targetHeight)
    }

    static func applyMildHighPassSharpen(
        pixels: inout [UInt8],
        width: Int,
        height: Int,
        amount: Double
    ) {
        let snapshot = pixels
        let weight = min(0.5, max(0.0, amount)) * 0.25
        for row in 1..<(height - 1) {
            for col in 1..<(width - 1) {
                let idx = (row * width + col) * 4
                let upIdx = ((row - 1) * width + col) * 4
                let downIdx = ((row + 1) * width + col) * 4
                let leftIdx = (row * width + (col - 1)) * 4
                let rightIdx = (row * width + (col + 1)) * 4
                for channel in 0..<3 {
                    let center = Double(snapshot[idx + channel])
                    let neighbors = Double(snapshot[upIdx + channel])
                        + Double(snapshot[downIdx + channel])
                        + Double(snapshot[leftIdx + channel])
                        + Double(snapshot[rightIdx + channel])
                    let sharpened = center + weight * (4.0 * center - neighbors)
                    pixels[idx + channel] = UInt8(min(255.0, max(0.0, sharpened.rounded())))
                }
            }
        }
    }

    static func destinationUTType(for url: URL) -> String {
        switch url.pathExtension.lowercased() {
        case "jpg", "jpeg":
            return UTType.jpeg.identifier
        case "heic", "heif":
            return UTType.heic.identifier
        case "tif", "tiff":
            return UTType.tiff.identifier
        default:
            return UTType.png.identifier
        }
    }
}
