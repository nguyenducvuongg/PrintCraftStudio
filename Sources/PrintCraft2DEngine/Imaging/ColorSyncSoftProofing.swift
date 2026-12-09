@preconcurrency import ColorSync
import CoreGraphics
import Foundation
import PrintCraftCore

/// Errors produced when loading ICC profiles or converting images via ColorSync.
public enum ColorSyncError: Error, Sendable, Equatable, LocalizedError {
    case unsupportedProfileExtension(URL)
    case unreadableProfile(URL)
    case invalidICCProfile(URL)
    case nonCMYKProfile(URL)
    case conversionFailed(reason: String)

    public var errorDescription: String? {
        switch self {
        case .unsupportedProfileExtension(let url):
            return "Unsupported ICC profile extension for '\(url.lastPathComponent)'."
        case .unreadableProfile(let url):
            return "Could not read ICC profile at '\(url.path)'."
        case .invalidICCProfile(let url):
            return "Invalid ICC profile data at '\(url.path)'."
        case .nonCMYKProfile(let url):
            return "Expected a CMYK ICC profile at '\(url.path)'."
        case .conversionFailed(let reason):
            return "ColorSync conversion failed: \(reason)"
        }
    }
}

/// Validates ICC profiles, applies perceptual + BPC soft proofing, and converts print output colorspaces.
public enum ColorSyncSoftProofing: Sendable {
    private static let allowedExtensions: Set<String> = ["icc", "icm"]

    /// Validates an `.icc`/`.icm` profile URL using `CGColorSpace(iccData:)`.
    public static func validateICCProfile(at url: URL) throws -> CGColorSpace {
        try loadValidatedProfile(at: url).colorSpace
    }

    /// Simulates target printer ICC gamut on an RGB preview `CGImage` using perceptual intent + BPC.
    public static func softProof(_ image: CGImage, iccProfileURL: URL) throws -> CGImage {
        let proof = try loadValidatedProfile(at: iccProfileURL)
        let display = try sRGBProfile()
        let source = try extractRGBABuffer(from: image, compositeOnWhite: false)

        let keys = try TransformKeys()
        let sequence: [[String: Any]] = [
            [
                keys.profile: source.profile,
                keys.intent: keys.perceptual,
                keys.tag: keys.deviceToPCS,
                keys.bpc: true
            ],
            [
                keys.profile: proof.colorSyncProfile,
                keys.intent: keys.perceptual,
                keys.tag: keys.pcsToDevice,
                keys.bpc: true
            ],
            [
                keys.profile: proof.colorSyncProfile,
                keys.intent: keys.perceptual,
                keys.tag: keys.deviceToPCS,
                keys.bpc: true
            ],
            [
                keys.profile: display.profile,
                keys.intent: keys.perceptual,
                keys.tag: keys.pcsToDevice,
                keys.bpc: true
            ]
        ]

        var converted = try runColorSyncTransform(
            sequence: sequence,
            width: image.width,
            height: image.height,
            sourceBytes: source.unpremultipliedBytes,
            sourceLayout: rgbaLayout(alpha: kColorSyncAlphaPremultipliedLast),
            destinationByteCount: source.unpremultipliedBytes.count,
            destinationLayout: rgbaLayout(alpha: kColorSyncAlphaPremultipliedLast)
        )
        reapplyAlpha(
            from: source.originalAlpha,
            into: &converted,
            premultiply: true
        )
        return try makeRGBACGImage(
            bytes: converted,
            width: image.width,
            height: image.height,
            colorSpace: display.colorSpace
        )
    }

    /// Ensures `image` is normalized in `sRGB` without double driver conversion for `PrintColorSpace.srgb`.
    public static func convertToSRGB(_ image: CGImage) throws -> CGImage {
        guard let srgbSpace = CGColorSpace(name: CGColorSpace.sRGB) else {
            throw ColorSyncError.conversionFailed(reason: "System sRGB color space unavailable.")
        }
        if image.colorSpace?.name == CGColorSpace.sRGB,
           image.bitsPerComponent == 8 {
            return image
        }
        let width = image.width
        let height = image.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        let drawn = bytes.withUnsafeMutableBytes { rawBuffer -> Bool in
            guard let base = rawBuffer.baseAddress,
                  let ctx = CGContext(
                      data: base,
                      width: width,
                      height: height,
                      bitsPerComponent: 8,
                      bytesPerRow: width * 4,
                      space: srgbSpace,
                      bitmapInfo: bitmapInfo
                  ) else {
                return false
            }
            ctx.setRenderingIntent(.perceptual)
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else {
            throw ColorSyncError.conversionFailed(reason: "Failed to convert image to sRGB.")
        }
        return try makeRGBACGImage(bytes: bytes, width: width, height: height, colorSpace: srgbSpace)
    }

    /// Converts `image` into an 8-bit CMYK `CGImage` via ColorSync for `PrintColorSpace.cmyk` PDF export.
    public static func convertToCMYK(_ image: CGImage, cmykIccURL: URL?) throws -> CGImage {
        let target: ValidatedProfile
        if let cmykIccURL {
            let loaded = try loadValidatedProfile(at: cmykIccURL)
            guard loaded.colorSpace.model == .cmyk else {
                throw ColorSyncError.nonCMYKProfile(cmykIccURL)
            }
            target = loaded
        } else {
            target = try genericCMYKProfile()
        }

        let source = try extractRGBABuffer(from: image, compositeOnWhite: true)
        let keys = try TransformKeys()
        let sequence: [[String: Any]] = [
            [
                keys.profile: source.profile,
                keys.intent: keys.perceptual,
                keys.tag: keys.deviceToPCS,
                keys.bpc: true
            ],
            [
                keys.profile: target.colorSyncProfile,
                keys.intent: keys.perceptual,
                keys.tag: keys.pcsToDevice,
                keys.bpc: true
            ]
        ]

        let cmykBytes = try runColorSyncTransform(
            sequence: sequence,
            width: image.width,
            height: image.height,
            sourceBytes: source.unpremultipliedBytes,
            sourceLayout: rgbaLayout(alpha: kColorSyncAlphaPremultipliedLast),
            destinationByteCount: image.width * image.height * 4,
            destinationLayout: rgbaLayout(alpha: kColorSyncAlphaNone)
        )
        return try makeCMYKCGImage(
            bytes: cmykBytes,
            width: image.width,
            height: image.height,
            colorSpace: target.colorSpace
        )
    }

    /// Reusable print-export helper matching `RenderAndPrintContract` Guarantee #6 (`srgb` vs `cmyk`).
    public static func convertForPrintOutput(
        _ image: CGImage,
        outputColorSpace: PrintColorSpace,
        iccProfileURL: URL?
    ) throws -> CGImage {
        switch outputColorSpace {
        case .srgb:
            return try convertToSRGB(image)
        case .cmyk:
            return try convertToCMYK(image, cmykIccURL: iccProfileURL)
        }
    }
}

private extension ColorSyncSoftProofing {
    struct ValidatedProfile {
        let colorSpace: CGColorSpace
        let colorSyncProfile: ColorSyncProfile
    }

    struct RGBABuffer {
        let profile: ColorSyncProfile
        let unpremultipliedBytes: [UInt8]
        let originalAlpha: [UInt8]
    }

    struct TransformKeys {
        let profile: String
        let intent: String
        let perceptual: String
        let tag: String
        let deviceToPCS: String
        let pcsToDevice: String
        let bpc: String

        init() throws {
            self.profile = try ColorSyncSoftProofing.unwrapCSString(kColorSyncProfile)
            self.intent = try ColorSyncSoftProofing.unwrapCSString(kColorSyncRenderingIntent)
            self.perceptual = try ColorSyncSoftProofing.unwrapCSString(kColorSyncRenderingIntentPerceptual)
            self.tag = try ColorSyncSoftProofing.unwrapCSString(kColorSyncTransformTag)
            self.deviceToPCS = try ColorSyncSoftProofing.unwrapCSString(kColorSyncTransformDeviceToPCS)
            self.pcsToDevice = try ColorSyncSoftProofing.unwrapCSString(kColorSyncTransformPCSToDevice)
            self.bpc = try ColorSyncSoftProofing.unwrapCSString(kColorSyncBlackPointCompensation)
        }
    }

    static func unwrapCSString(_ raw: Unmanaged<CFString>?) throws -> String {
        guard let raw else {
            throw ColorSyncError.conversionFailed(reason: "ColorSync constant unavailable.")
        }
        return raw.takeUnretainedValue() as String
    }

    static func loadValidatedProfile(at url: URL) throws -> ValidatedProfile {
        let ext = url.pathExtension.lowercased()
        guard allowedExtensions.contains(ext) else {
            throw ColorSyncError.unsupportedProfileExtension(url)
        }
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            throw ColorSyncError.unreadableProfile(url)
        }
        guard let colorSpace = CGColorSpace(iccData: data as CFData),
              let csProfile = ColorSyncProfileCreate(data as CFData, nil)?.takeRetainedValue() else {
            throw ColorSyncError.invalidICCProfile(url)
        }
        return ValidatedProfile(colorSpace: colorSpace, colorSyncProfile: csProfile)
    }

    static func sRGBProfile() throws -> (colorSpace: CGColorSpace, profile: ColorSyncProfile) {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let icc = space.copyICCData(),
              let prof = ColorSyncProfileCreate(icc, nil)?.takeRetainedValue() else {
            throw ColorSyncError.conversionFailed(reason: "System sRGB ICC profile unavailable.")
        }
        return (space, prof)
    }

    static func genericCMYKProfile() throws -> ValidatedProfile {
        guard let space = CGColorSpace(name: CGColorSpace.genericCMYK),
              let icc = space.copyICCData(),
              let prof = ColorSyncProfileCreate(icc, nil)?.takeRetainedValue() else {
            throw ColorSyncError.conversionFailed(reason: "System Generic CMYK profile unavailable.")
        }
        return ValidatedProfile(colorSpace: space, colorSyncProfile: prof)
    }

    static func extractRGBABuffer(from image: CGImage, compositeOnWhite: Bool = false) throws -> RGBABuffer {
        let (chosenSpace, chosenProfile) = try resolveSourceColorSpace(for: image)
        let width = image.width
        let height = image.height
        var rgba = [UInt8](repeating: 0, count: width * height * 4)
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        let drawn = rgba.withUnsafeMutableBytes { rawBuffer -> Bool in
            guard let base = rawBuffer.baseAddress,
                  let ctx = CGContext(
                      data: base,
                      width: width,
                      height: height,
                      bitsPerComponent: 8,
                      bytesPerRow: width * 4,
                      space: chosenSpace,
                      bitmapInfo: bitmapInfo
                  ) else {
                return false
            }
            if compositeOnWhite {
                let white = CGColor(colorSpace: chosenSpace, components: [1.0, 1.0, 1.0, 1.0])
                    ?? CGColor(srgbRed: 1.0, green: 1.0, blue: 1.0, alpha: 1.0)
                ctx.setFillColor(white)
                ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
            }
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else {
            throw ColorSyncError.conversionFailed(reason: "Failed to rasterize source image.")
        }

        let pixelCount = width * height
        if compositeOnWhite {
            return RGBABuffer(
                profile: chosenProfile,
                unpremultipliedBytes: rgba,
                originalAlpha: [UInt8](repeating: 255, count: pixelCount)
            )
        }
        let alphas = unpremultiplyRGBABuffer(&rgba, pixelCount: pixelCount)
        return RGBABuffer(profile: chosenProfile, unpremultipliedBytes: rgba, originalAlpha: alphas)
    }

    static func resolveSourceColorSpace(for image: CGImage) throws -> (CGColorSpace, ColorSyncProfile) {
        if let imgSpace = image.colorSpace,
           imgSpace.model == .rgb,
           let icc = imgSpace.copyICCData(),
           let prof = ColorSyncProfileCreate(icc, nil)?.takeRetainedValue() {
            return (imgSpace, prof)
        }
        return try sRGBProfile()
    }

    static func unpremultiplyRGBABuffer(_ rgba: inout [UInt8], pixelCount: Int) -> [UInt8] {
        var alphas = [UInt8](repeating: 255, count: pixelCount)
        for index in 0..<pixelCount {
            let offset = index * 4
            let alpha = rgba[offset + 3]
            alphas[index] = alpha
            if alpha > 0 && alpha < 255 {
                let scale = 255.0 / Double(alpha)
                rgba[offset] = UInt8(min(255.0, (Double(rgba[offset]) * scale).rounded()))
                rgba[offset + 1] = UInt8(min(255.0, (Double(rgba[offset + 1]) * scale).rounded()))
                rgba[offset + 2] = UInt8(min(255.0, (Double(rgba[offset + 2]) * scale).rounded()))
            }
            rgba[offset + 3] = 255
        }
        return alphas
    }

    static func rgbaLayout(alpha: ColorSyncAlphaInfo) -> ColorSyncDataLayout {
        ColorSyncDataLayout(alpha.rawValue) | ColorSyncDataLayout(kColorSyncByteOrderDefault)
    }

    static func runColorSyncTransform(
        sequence: [[String: Any]],
        width: Int,
        height: Int,
        sourceBytes: [UInt8],
        sourceLayout: ColorSyncDataLayout,
        destinationByteCount: Int,
        destinationLayout: ColorSyncDataLayout
    ) throws -> [UInt8] {
        guard let transform = ColorSyncTransformCreate(sequence as CFArray, nil)?.takeRetainedValue() else {
            throw ColorSyncError.conversionFailed(reason: "Could not build ColorSync transform.")
        }
        var output = [UInt8](repeating: 0, count: destinationByteCount)
        let ok = sourceBytes.withUnsafeBytes { srcPtr in
            output.withUnsafeMutableBytes { dstPtr in
                guard let srcBase = srcPtr.baseAddress,
                      let dstBase = dstPtr.baseAddress else {
                    return false
                }
                return ColorSyncTransformConvert(
                    transform,
                    width,
                    height,
                    dstBase,
                    kColorSync8BitInteger,
                    destinationLayout,
                    width * 4,
                    srcBase,
                    kColorSync8BitInteger,
                    sourceLayout,
                    width * 4,
                    nil
                )
            }
        }
        guard ok else {
            throw ColorSyncError.conversionFailed(reason: "ColorSync pixel conversion returned false.")
        }
        return output
    }

    static func reapplyAlpha(
        from alphas: [UInt8],
        into rgba: inout [UInt8],
        premultiply: Bool
    ) {
        for index in 0..<alphas.count {
            let alpha = alphas[index]
            let offset = index * 4
            if premultiply && alpha < 255 {
                let factor = Double(alpha) / 255.0
                rgba[offset] = UInt8((Double(rgba[offset]) * factor).rounded())
                rgba[offset + 1] = UInt8((Double(rgba[offset + 1]) * factor).rounded())
                rgba[offset + 2] = UInt8((Double(rgba[offset + 2]) * factor).rounded())
            }
            rgba[offset + 3] = alpha
        }
    }

    static func makeRGBACGImage(
        bytes: [UInt8],
        width: Int,
        height: Int,
        colorSpace: CGColorSpace
    ) throws -> CGImage {
        let data = Data(bytes)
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
            throw ColorSyncError.conversionFailed(reason: "Failed to construct output RGB CGImage.")
        }
        return image
    }

    static func makeCMYKCGImage(
        bytes: [UInt8],
        width: Int,
        height: Int,
        colorSpace: CGColorSpace
    ) throws -> CGImage {
        let data = Data(bytes)
        guard let provider = CGDataProvider(data: data as CFData),
              let image = CGImage(
                  width: width,
                  height: height,
                  bitsPerComponent: 8,
                  bitsPerPixel: 32,
                  bytesPerRow: width * 4,
                  space: colorSpace,
                  bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue),
                  provider: provider,
                  decode: nil,
                  shouldInterpolate: true,
                  intent: .perceptual
              ) else {
            throw ColorSyncError.conversionFailed(reason: "Failed to construct output CMYK CGImage.")
        }
        return image
    }
}
