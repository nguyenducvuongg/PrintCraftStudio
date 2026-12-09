import CoreGraphics
import Foundation

/// CIE L*a*b* color representation (D65 illuminant, 2° standard observer).
public struct LabColor: Sendable, Codable, Equatable, Hashable {
    public let lightness: Double
    public let a: Double
    public let b: Double

    public init(lightness: Double, a: Double, b: Double) {
        self.lightness = lightness
        self.a = a
        self.b = b
    }
}

/// Preserves original portrait skin and cloth color fidelity after AI upscaling via CIE LAB statistics matching.
public enum LabColorMatcher: Sendable {
    private static let d65WhiteX = 0.95047
    private static let d65WhiteY = 1.00000
    private static let d65WhiteZ = 1.08883
    private static let labEpsilon = 216.0 / 24_389.0
    private static let labKappa = 24_389.0 / 27.0
    private static let labDelta = 6.0 / 29.0

    /// Converts normalized sRGB components `[0, 1]` to CIE `L*a*b*` via Linear RGB -> XYZ (D65).
    public static func srgbToLab(red: Double, green: Double, blue: Double) -> LabColor {
        let linR = srgbToLinear(min(1.0, max(0.0, red)))
        let linG = srgbToLinear(min(1.0, max(0.0, green)))
        let linB = srgbToLinear(min(1.0, max(0.0, blue)))

        let xVal = 0.4124564 * linR + 0.3575761 * linG + 0.1804375 * linB
        let yVal = 0.2126729 * linR + 0.7151522 * linG + 0.0721750 * linB
        let zVal = 0.0193339 * linR + 0.1191920 * linG + 0.9503041 * linB

        let fx = labForward(xVal / d65WhiteX)
        let fy = labForward(yVal / d65WhiteY)
        let fz = labForward(zVal / d65WhiteZ)

        return LabColor(
            lightness: 116.0 * fy - 16.0,
            a: 500.0 * (fx - fy),
            b: 200.0 * (fy - fz)
        )
    }

    /// Converts CIE `L*a*b*` back to normalized sRGB `[0, 1]` with safe gamut clamping.
    public static func labToSrgb(_ lab: LabColor) -> (red: Double, green: Double, blue: Double) {
        let fy = (lab.lightness + 16.0) / 116.0
        let fx = lab.a / 500.0 + fy
        let fz = fy - lab.b / 200.0

        let xVal = d65WhiteX * labInverse(fx)
        let yVal = d65WhiteY * labInverse(fy)
        let zVal = d65WhiteZ * labInverse(fz)

        let linR = 3.2404542 * xVal - 1.5371385 * yVal - 0.4985314 * zVal
        let linG = -0.9692660 * xVal + 1.8760108 * yVal + 0.0415560 * zVal
        let linB = 0.0556434 * xVal - 0.2040259 * yVal + 1.0572252 * zVal

        return (
            linearToSrgb(linR),
            linearToSrgb(linG),
            linearToSrgb(linB)
        )
    }

    /// Computes mean CIE `L*a*b*` across all non-transparent pixels in `image`.
    public static func averageLab(of image: CGImage) throws -> LabColor {
        let buffer = try extractSRGBABuffer(from: image)
        guard let stats = computeLabStats(in: buffer.pixels, width: buffer.width, height: buffer.height) else {
            return LabColor(lightness: 0.0, a: 0.0, b: 0.0)
        }
        return stats.mean
    }

    /// Transfers CIE `L*a*b*` mean and standard deviation of `original` onto `upscaled`.
    public static func matchColor(upscaled: CGImage, toOriginal original: CGImage) throws -> CGImage {
        let originalBuffer = try extractSRGBABuffer(from: original)
        var upscaledBuffer = try extractSRGBABuffer(from: upscaled)

        guard let origStats = computeLabStats(
            in: originalBuffer.pixels,
            width: originalBuffer.width,
            height: originalBuffer.height
        ),
        let upStats = computeLabStats(
            in: upscaledBuffer.pixels,
            width: upscaledBuffer.width,
            height: upscaledBuffer.height
        ) else {
            return upscaled
        }

        applyLabTransfer(
            pixels: &upscaledBuffer.pixels,
            sourceStats: upStats,
            targetStats: origStats
        )
        return try buildSRGBACGImage(
            pixels: upscaledBuffer.pixels,
            width: upscaledBuffer.width,
            height: upscaledBuffer.height,
            colorSpace: upscaledBuffer.colorSpace
        )
    }
}

private extension LabColorMatcher {
    struct RGBABuffer {
        var pixels: [UInt8]
        let width: Int
        let height: Int
        let colorSpace: CGColorSpace
    }

    struct LabStatistics {
        let mean: LabColor
        let stdL: Double
        let stdA: Double
        let stdB: Double
    }

    static func srgbToLinear(_ channel: Double) -> Double {
        channel <= 0.04045 ? (channel / 12.92) : pow((channel + 0.055) / 1.055, 2.4)
    }

    static func linearToSrgb(_ channel: Double) -> Double {
        let clamped = min(1.0, max(0.0, channel))
        if clamped <= 0.0031308 {
            return 12.92 * clamped
        }
        return min(1.0, max(0.0, 1.055 * pow(clamped, 1.0 / 2.4) - 0.055))
    }

    static func labForward(_ ratio: Double) -> Double {
        ratio > labEpsilon ? cbrt(ratio) : (labKappa * ratio + 16.0) / 116.0
    }

    static func labInverse(_ factor: Double) -> Double {
        if factor > labDelta {
            return factor * factor * factor
        }
        return 3.0 * labDelta * labDelta * (factor - 4.0 / 29.0)
    }

    static func extractSRGBABuffer(from image: CGImage) throws -> RGBABuffer {
        let width = image.width
        let height = image.height
        guard width > 0, height > 0,
              let srgb = CGColorSpace(name: CGColorSpace.sRGB) else {
            throw AIError.upscaleFailed("Invalid CGImage dimensions for LAB color analysis.")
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
            throw AIError.upscaleFailed("Failed to rasterize CGImage into sRGB buffer.")
        }
        return RGBABuffer(pixels: pixels, width: width, height: height, colorSpace: srgb)
    }

    static func computeLabStats(in pixels: [UInt8], width: Int, height: Int) -> LabStatistics? {
        let pixelCount = width * height
        var sumL = 0.0
        var sumA = 0.0
        var sumB = 0.0
        var visibleCount = 0

        for index in 0..<pixelCount {
            let offset = index * 4
            guard let lab = pixelLab(in: pixels, offset: offset) else { continue }
            sumL += lab.lightness
            sumA += lab.a
            sumB += lab.b
            visibleCount += 1
        }
        guard visibleCount > 0 else { return nil }

        let countDouble = Double(visibleCount)
        let mean = LabColor(
            lightness: sumL / countDouble,
            a: sumA / countDouble,
            b: sumB / countDouble
        )

        var varL = 0.0
        var varA = 0.0
        var varB = 0.0
        for index in 0..<pixelCount {
            let offset = index * 4
            guard let lab = pixelLab(in: pixels, offset: offset) else { continue }
            let diffL = lab.lightness - mean.lightness
            let diffA = lab.a - mean.a
            let diffB = lab.b - mean.b
            varL += diffL * diffL
            varA += diffA * diffA
            varB += diffB * diffB
        }
        return LabStatistics(
            mean: mean,
            stdL: sqrt(varL / countDouble),
            stdA: sqrt(varA / countDouble),
            stdB: sqrt(varB / countDouble)
        )
    }

    static func pixelLab(in pixels: [UInt8], offset: Int) -> LabColor? {
        let alpha = pixels[offset + 3]
        guard alpha > 0 else { return nil }
        let invAlpha = alpha == 255 ? (1.0 / 255.0) : (1.0 / Double(alpha))
        let red = min(1.0, Double(pixels[offset]) * invAlpha)
        let green = min(1.0, Double(pixels[offset + 1]) * invAlpha)
        let blue = min(1.0, Double(pixels[offset + 2]) * invAlpha)
        return srgbToLab(red: red, green: green, blue: blue)
    }

    static func applyLabTransfer(
        pixels: inout [UInt8],
        sourceStats: LabStatistics,
        targetStats: LabStatistics
    ) {
        let pixelCount = pixels.count / 4
        for index in 0..<pixelCount {
            let offset = index * 4
            let alpha = pixels[offset + 3]
            guard alpha > 0, let lab = pixelLab(in: pixels, offset: offset) else { continue }

            let nextL = min(100.0, max(0.0, transferChannel(
                lab.lightness,
                srcMean: sourceStats.mean.lightness,
                srcStd: sourceStats.stdL,
                dstMean: targetStats.mean.lightness,
                dstStd: targetStats.stdL
            )))
            let nextA = min(128.0, max(-128.0, transferChannel(
                lab.a,
                srcMean: sourceStats.mean.a,
                srcStd: sourceStats.stdA,
                dstMean: targetStats.mean.a,
                dstStd: targetStats.stdA
            )))
            let nextB = min(128.0, max(-128.0, transferChannel(
                lab.b,
                srcMean: sourceStats.mean.b,
                srcStd: sourceStats.stdB,
                dstMean: targetStats.mean.b,
                dstStd: targetStats.stdB
            )))

            let rgb = labToSrgb(LabColor(lightness: nextL, a: nextA, b: nextB))
            let scale = alpha == 255 ? 255.0 : Double(alpha)
            pixels[offset] = UInt8(min(255.0, max(0.0, (rgb.red * scale).rounded())))
            pixels[offset + 1] = UInt8(min(255.0, max(0.0, (rgb.green * scale).rounded())))
            pixels[offset + 2] = UInt8(min(255.0, max(0.0, (rgb.blue * scale).rounded())))
        }
    }

    static func transferChannel(
        _ value: Double,
        srcMean: Double,
        srcStd: Double,
        dstMean: Double,
        dstStd: Double
    ) -> Double {
        guard srcStd >= 1e-4 else {
            return dstMean
        }
        let scale = min(4.0, max(0.2, dstStd / srcStd))
        return dstMean + (value - srcMean) * scale
    }

    static func buildSRGBACGImage(
        pixels: [UInt8],
        width: Int,
        height: Int,
        colorSpace: CGColorSpace
    ) throws -> CGImage {
        let data = Data(pixels)
        guard let provider = CGDataProvider(data: data as CFData),
              let image = CGImage(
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
            throw AIError.upscaleFailed("Failed to create LAB-matched output CGImage.")
        }
        return image
    }
}
