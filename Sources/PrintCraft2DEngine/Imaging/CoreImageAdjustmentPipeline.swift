import CoreGraphics
import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation
import ImageIO
import Metal
import PrintCraftCore

/// Errors thrown during non-destructive image pipeline rendering.
public enum ImagePipelineError: Error, Sendable, Equatable, LocalizedError {
    case invalidTargetPixelSize(CGSize)
    case unreadableSourceImage(URL)
    case renderFailed(URL)

    public var errorDescription: String? {
        switch self {
        case .invalidTargetPixelSize(let size):
            return "Invalid target pixel size: \(size.width)x\(size.height)."
        case .unreadableSourceImage(let url):
            return "Unable to load source image at '\(url.path)'."
        case .renderFailed(let url):
            return "Failed to render preview output for '\(url.path)'."
        }
    }
}

/// Contract defined in `RenderAndPrintContract.md` for DPI & non-destructive CoreImage rendering.
public protocol ImageProcessingPipelineProtocol: Sendable {
    func computeDpi(pixelWidth: Int, pixelHeight: Int, targetMm: SizeMm, cropZoom: Double) -> DpiCheckResult
    func renderPreviewCGImage(
        item: OrderPhotoItem,
        sourceURL: URL,
        targetPixelSize: CGSize,
        softProofIccURL: URL?
    ) throws -> CGImage
}

/// Non-destructive GPU Metal-backed `CoreImage` pipeline supporting crop, filters, presets, PDFs, and soft proofing.
public struct CoreImageAdjustmentPipeline: ImageProcessingPipelineProtocol {
    private static let sharedContext: CIContext = makeSharedContext()
    private static let canEvaluateCoreImage: Bool = probeCoreImage(sharedContext)
    private static let maxPdfRasterDimension: Int = 4096

    private let context: CIContext
    private let pdfExtractor: PdfPageExtractor

    public init(pdfExtractor: PdfPageExtractor = PdfPageExtractor()) {
        self.context = Self.sharedContext
        self.pdfExtractor = pdfExtractor
    }

    public func computeDpi(
        pixelWidth: Int,
        pixelHeight: Int,
        targetMm: SizeMm,
        cropZoom: Double
    ) -> DpiCheckResult {
        DpiAnalyzer.compute(
            pixelWidth: pixelWidth,
            pixelHeight: pixelHeight,
            targetMm: targetMm,
            cropZoom: cropZoom
        )
    }

    public func renderPreviewCGImage(
        item: OrderPhotoItem,
        sourceURL: URL,
        targetPixelSize: CGSize,
        softProofIccURL: URL?
    ) throws -> CGImage {
        guard targetPixelSize.width.isFinite,
              targetPixelSize.height.isFinite,
              targetPixelSize.width >= 1.0,
              targetPixelSize.height >= 1.0 else {
            throw ImagePipelineError.invalidTargetPixelSize(targetPixelSize)
        }
        let targetWidth = Int(targetPixelSize.width.rounded())
        let targetHeight = Int(targetPixelSize.height.rounded())

        guard let srgbSpace = CGColorSpace(name: CGColorSpace.sRGB) else {
            throw ImagePipelineError.renderFailed(sourceURL)
        }

        let rendered: CGImage
        if Self.canEvaluateCoreImage,
           let ciRendered = try renderViaCoreImage(
            item: item,
            sourceURL: sourceURL,
            targetWidth: targetWidth,
            targetHeight: targetHeight,
            srgbSpace: srgbSpace
        ) {
            rendered = ciRendered
        } else {
            // Headless/sandboxed fallback when CoreImage Metal & software XPC renderers are unavailable.
            rendered = try renderFallbackCGImage(
                item: item,
                sourceURL: sourceURL,
                targetWidth: targetWidth,
                targetHeight: targetHeight,
                srgbSpace: srgbSpace
            )
        }

        if let softProofIccURL {
            return try ColorSyncSoftProofing.softProof(rendered, iccProfileURL: softProofIccURL)
        }
        return rendered
    }
}

private extension CoreImageAdjustmentPipeline {
    static func makeSharedContext() -> CIContext {
        if let device = MTLCreateSystemDefaultDevice() {
            return CIContext(mtlDevice: device, options: [.cacheIntermediates: false])
        }
        return CIContext(options: [.useSoftwareRenderer: true, .cacheIntermediates: false])
    }

    static func probeCoreImage(_ context: CIContext) -> Bool {
        let probeImage = CIImage(color: CIColor.gray).cropped(to: CGRect(x: 0, y: 0, width: 2, height: 2))
        return context.createCGImage(probeImage, from: probeImage.extent) != nil
    }

    func renderViaCoreImage(
        item: OrderPhotoItem,
        sourceURL: URL,
        targetWidth: Int,
        targetHeight: Int,
        srgbSpace: CGColorSpace
    ) throws -> CGImage? {
        let sourceCI = try loadSourceCIImage(
            item: item,
            sourceURL: sourceURL,
            targetWidth: targetWidth,
            targetHeight: targetHeight
        )
        let cropRect = computeCropRect(
            extent: sourceCI.extent,
            cropX: item.cropX,
            cropY: item.cropY,
            cropZoom: item.cropZoom,
            targetAspect: Double(targetWidth) / Double(targetHeight),
            bottomUp: true
        )

        var working = sourceCI.cropped(to: cropRect)
        working = applyColorPreset(item.colorPreset, to: working)
        working = applyManualAdjustments(item: item, to: working)

        let translate = CGAffineTransform(translationX: -cropRect.origin.x, y: -cropRect.origin.y)
        let scale = CGAffineTransform(
            scaleX: CGFloat(targetWidth) / cropRect.width,
            y: CGFloat(targetHeight) / cropRect.height
        )
        let outputBounds = CGRect(x: 0, y: 0, width: targetWidth, height: targetHeight)
        let scaled = working
            .transformed(by: translate)
            .clampedToExtent()
            .transformed(by: scale)
            .cropped(to: outputBounds)

        return context.createCGImage(scaled, from: outputBounds, format: .RGBA8, colorSpace: srgbSpace)
    }

    func loadSourceCIImage(
        item: OrderPhotoItem,
        sourceURL: URL,
        targetWidth: Int,
        targetHeight: Int
    ) throws -> CIImage {
        if item.sourceKind == .pdfPage {
            let zoomFactor = max(1, Int(ceil(max(1.0, item.cropZoom))))
            let maxDim = min(Self.maxPdfRasterDimension, max(targetWidth, targetHeight) * zoomFactor)
            let pdfCG = try pdfExtractor.renderPageThumbnail(
                pdfURL: sourceURL,
                pageIndex: item.pdfPageIndex ?? 0,
                maxPixelDimension: maxDim
            )
            return CIImage(cgImage: pdfCG)
        }
        guard let image = CIImage(contentsOf: sourceURL, options: [.applyOrientationProperty: true]),
              !image.extent.isEmpty else {
            throw ImagePipelineError.unreadableSourceImage(sourceURL)
        }
        return image
    }

    func applyColorPreset(_ preset: ColorPresetName, to image: CIImage) -> CIImage {
        switch preset {
        case .none:
            return image
        case .auto:
            let filters = image.autoAdjustmentFilters(options: [.enhance: true, .redEye: false])
            return filters.reduce(image) { current, filter in
                filter.setValue(current, forKey: kCIInputImageKey)
                return filter.outputImage ?? current
            }
        case .brightSkin:
            let exposure = CIFilter.exposureAdjust()
            exposure.inputImage = image
            exposure.ev = 0.25
            let controls = CIFilter.colorControls()
            controls.inputImage = exposure.outputImage ?? image
            controls.brightness = 0.04
            controls.contrast = 1.03
            controls.saturation = 1.04
            let temp = CIFilter.temperatureAndTint()
            temp.inputImage = controls.outputImage ?? image
            temp.neutral = CIVector(x: 6500.0, y: 0.0)
            temp.targetNeutral = CIVector(x: 6250.0, y: 0.0)
            return temp.outputImage ?? controls.outputImage ?? image
        case .clear:
            let controls = CIFilter.colorControls()
            controls.inputImage = image
            controls.brightness = 0.01
            controls.contrast = 1.12
            controls.saturation = 1.08
            let vibrance = CIFilter.vibrance()
            vibrance.inputImage = controls.outputImage ?? image
            vibrance.amount = 0.22
            let sharpen = CIFilter.sharpenLuminance()
            sharpen.inputImage = vibrance.outputImage ?? image
            sharpen.sharpness = 0.35
            return sharpen.outputImage ?? vibrance.outputImage ?? image
        }
    }

    func applyManualAdjustments(item: OrderPhotoItem, to image: CIImage) -> CIImage {
        var current = image
        if item.brightness != 0.0 || item.contrast != 0.0 {
            let controls = CIFilter.colorControls()
            controls.inputImage = current
            controls.brightness = Float((item.brightness / 100.0) * 0.4)
            let contrastDelta = item.contrast >= 0.0
                ? (item.contrast / 100.0) * 0.75
                : (item.contrast / 100.0) * 0.65
            controls.contrast = Float(1.0 + contrastDelta)
            current = controls.outputImage ?? current
        }
        if item.temperature != 0.0 {
            let temp = CIFilter.temperatureAndTint()
            temp.inputImage = current
            temp.neutral = CIVector(x: 6500.0, y: 0.0)
            temp.targetNeutral = CIVector(x: 6500.0 - item.temperature * 25.0, y: 0.0)
            current = temp.outputImage ?? current
        }
        return current
    }

    func computeCropRect(
        extent: CGRect,
        cropX: Double,
        cropY: Double,
        cropZoom: Double,
        targetAspect: Double,
        bottomUp: Bool
    ) -> CGRect {
        let srcW = Double(extent.width)
        let srcH = Double(extent.height)
        let srcAspect = srcW / max(1.0, srcH)

        let baseWidth = srcAspect > targetAspect ? srcH * targetAspect : srcW
        let baseHeight = srcAspect > targetAspect ? srcH : srcW / max(1e-6, targetAspect)
        let zoom = cropZoom.isFinite ? max(1.0, cropZoom) : 1.0
        let cropWidth = max(1.0, baseWidth / zoom)
        let cropHeight = max(1.0, baseHeight / zoom)

        let clampedX = cropX.isFinite ? min(1.0, max(0.0, cropX)) : 0.5
        let clampedY = cropY.isFinite ? min(1.0, max(0.0, cropY)) : 0.5
        let slackX = max(0.0, srcW - cropWidth)
        let slackY = max(0.0, srcH - cropHeight)
        let normalizedY = bottomUp ? (1.0 - clampedY) : clampedY

        let originX = Double(extent.minX) + slackX * clampedX
        let originY = Double(extent.minY) + slackY * normalizedY
        return CGRect(x: originX, y: originY, width: cropWidth, height: cropHeight)
    }

    func renderFallbackCGImage(
        item: OrderPhotoItem,
        sourceURL: URL,
        targetWidth: Int,
        targetHeight: Int,
        srgbSpace: CGColorSpace
    ) throws -> CGImage {
        let sourceCG = try loadOrientedCGImage(
            item: item,
            sourceURL: sourceURL,
            targetWidth: targetWidth,
            targetHeight: targetHeight
        )
        let extent = CGRect(x: 0, y: 0, width: sourceCG.width, height: sourceCG.height)
        let cropRect = computeCropRect(
            extent: extent,
            cropX: item.cropX,
            cropY: item.cropY,
            cropZoom: item.cropZoom,
            targetAspect: Double(targetWidth) / Double(targetHeight),
            bottomUp: false
        )
        let cropped = sourceCG.cropping(to: cropRect.integral) ?? sourceCG

        var pixels = [UInt8](repeating: 0, count: targetWidth * targetHeight * 4)
        let drawn = pixels.withUnsafeMutableBytes { rawBuffer -> Bool in
            guard let base = rawBuffer.baseAddress,
                  let ctx = CGContext(
                      data: base,
                      width: targetWidth,
                      height: targetHeight,
                      bitsPerComponent: 8,
                      bytesPerRow: targetWidth * 4,
                      space: srgbSpace,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                  ) else {
                return false
            }
            ctx.interpolationQuality = .high
            ctx.draw(cropped, in: CGRect(x: 0, y: 0, width: targetWidth, height: targetHeight))
            return true
        }
        guard drawn else {
            throw ImagePipelineError.renderFailed(sourceURL)
        }

        applyFallbackPixelAdjustments(item: item, pixels: &pixels)
        return try buildRGBACGImage(
            pixels: pixels,
            width: targetWidth,
            height: targetHeight,
            colorSpace: srgbSpace,
            sourceURL: sourceURL
        )
    }

    func buildRGBACGImage(
        pixels: [UInt8],
        width: Int,
        height: Int,
        colorSpace: CGColorSpace,
        sourceURL: URL
    ) throws -> CGImage {
        let data = Data(pixels)
        guard let provider = CGDataProvider(data: data as CFData),
              let output = CGImage(
                  width: width,
                  height: height,
                  bitsPerComponent: 8,
                  bitsPerPixel: 32,
                  bytesPerRow: width * 4,
                  space: colorSpace,
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                  provider: provider,
                  decode: nil,
                  shouldInterpolate: true,
                  intent: .perceptual
              ) else {
            throw ImagePipelineError.renderFailed(sourceURL)
        }
        return output
    }

    func loadOrientedCGImage(
        item: OrderPhotoItem,
        sourceURL: URL,
        targetWidth: Int,
        targetHeight: Int
    ) throws -> CGImage {
        if item.sourceKind == .pdfPage {
            let zoomFactor = max(1, Int(ceil(max(1.0, item.cropZoom))))
            let maxDim = min(Self.maxPdfRasterDimension, max(targetWidth, targetHeight) * zoomFactor)
            return try pdfExtractor.renderPageThumbnail(
                pdfURL: sourceURL,
                pageIndex: item.pdfPageIndex ?? 0,
                maxPixelDimension: maxDim
            )
        }
        let sourceOpts = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(sourceURL as CFURL, sourceOpts),
              CGImageSourceGetCount(source) > 0,
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, sourceOpts) as? [CFString: Any],
              let pxW = props[kCGImagePropertyPixelWidth] as? Int,
              let pxH = props[kCGImagePropertyPixelHeight] as? Int,
              pxW > 0, pxH > 0 else {
            throw ImagePipelineError.unreadableSourceImage(sourceURL)
        }
        let orientation = (props[kCGImagePropertyOrientation] as? Int) ?? 1
        if orientation == 1,
           let direct = CGImageSourceCreateImageAtIndex(source, 0, nil) {
            return direct
        }
        let thumbOpts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: max(pxW, pxH)
        ]
        guard let oriented = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbOpts as CFDictionary) else {
            throw ImagePipelineError.unreadableSourceImage(sourceURL)
        }
        return oriented
    }

    func applyFallbackPixelAdjustments(item: OrderPhotoItem, pixels: inout [UInt8]) {
        let presetBoost = fallbackPresetFactors(item.colorPreset)
        let brightnessAdd = ((item.brightness / 100.0) * 0.4 + presetBoost.brightness) * 255.0
        let contrastDelta = item.contrast >= 0.0
            ? (item.contrast / 100.0) * 0.75
            : (item.contrast / 100.0) * 0.65
        let contrastScale = (1.0 + contrastDelta) * presetBoost.contrast
        let tempShift = (item.temperature / 100.0) * 35.0 + presetBoost.warmShift

        guard brightnessAdd != 0.0 || contrastScale != 1.0 || tempShift != 0.0 else {
            return
        }

        let count = pixels.count / 4
        for idx in 0..<count {
            let offset = idx * 4
            var red = (Double(pixels[offset]) - 127.5) * contrastScale + 127.5 + brightnessAdd + tempShift
            var green = (Double(pixels[offset + 1]) - 127.5) * contrastScale + 127.5 + brightnessAdd
            var blue = (Double(pixels[offset + 2]) - 127.5) * contrastScale + 127.5 + brightnessAdd - tempShift
            red = min(255.0, max(0.0, red))
            green = min(255.0, max(0.0, green))
            blue = min(255.0, max(0.0, blue))
            pixels[offset] = UInt8(red.rounded())
            pixels[offset + 1] = UInt8(green.rounded())
            pixels[offset + 2] = UInt8(blue.rounded())
        }
    }

    func fallbackPresetFactors(_ preset: ColorPresetName) -> (brightness: Double, contrast: Double, warmShift: Double) {
        switch preset {
        case .none:
            return (0.0, 1.0, 0.0)
        case .auto:
            return (0.02, 1.08, 0.0)
        case .brightSkin:
            return (0.08, 1.03, 6.0)
        case .clear:
            return (0.01, 1.12, -3.0)
        }
    }
}
