import CoreGraphics
import Foundation
import ImageIO
@testable import PrintCraftAI
@testable import PrintCraftCore
import UniformTypeIdentifiers

extension StoragePaths {
    static func temporaryFixture() -> StoragePaths {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("PrintCraftAITest-\(UUID().uuidString)", isDirectory: true)
        return StoragePaths(rootDirectory: root)
    }
}

enum AITestFixtureError: Error {
    case contextCreationFailed
    case imageEncodingFailed(URL)
    case imageLoadFailed(URL)
}

enum TestImageFixture {
    static func makeTempDirectory() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("PrintCraftAITest-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static func tempFile(data: Data, fileName: String = "fixture.bin") throws -> URL {
        let dir = try makeTempDirectory()
        let fileURL = dir.appendingPathComponent(fileName, isDirectory: false)
        try data.write(to: fileURL, options: .atomic)
        return fileURL
    }

    static func makeCGImage(
        width: Int,
        height: Int,
        rgb: (UInt8, UInt8, UInt8)
    ) throws -> CGImage {
        try buildRGBACGImage(width: width, height: height) { _, _ in
            (rgb.0, rgb.1, rgb.2, 255)
        }
    }

    static func makeSolidRgbaCGImage(
        width: Int,
        height: Int,
        rgba: (UInt8, UInt8, UInt8, UInt8)
    ) throws -> CGImage {
        let factor = Double(rgba.3) / 255.0
        let premulR = UInt8((Double(rgba.0) * factor).rounded())
        let premulG = UInt8((Double(rgba.1) * factor).rounded())
        let premulB = UInt8((Double(rgba.2) * factor).rounded())
        return try buildRGBACGImage(width: width, height: height) { _, _ in
            (premulR, premulG, premulB, rgba.3)
        }
    }

    static func pixelRGBA(in image: CGImage, x: Int, y: Int) throws -> (r: UInt8, g: UInt8, b: UInt8, a: UInt8) {
        let clampedX = max(0, min(image.width - 1, x))
        let clampedY = max(0, min(image.height - 1, y))
        guard let srgb = CGColorSpace(name: CGColorSpace.sRGB) else {
            throw AITestFixtureError.contextCreationFailed
        }
        var pixels = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let drawn = pixels.withUnsafeMutableBytes { rawBuffer -> Bool in
            guard let base = rawBuffer.baseAddress,
                  let ctx = CGContext(
                      data: base,
                      width: image.width,
                      height: image.height,
                      bitsPerComponent: 8,
                      bytesPerRow: image.width * 4,
                      space: srgb,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                  ) else {
                return false
            }
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        guard drawn else {
            throw AITestFixtureError.contextCreationFailed
        }
        let offset = (clampedY * image.width + clampedX) * 4
        return (pixels[offset], pixels[offset + 1], pixels[offset + 2], pixels[offset + 3])
    }

    static func makeSkinAndClothCGImage(width: Int, height: Int) throws -> CGImage {
        try buildRGBACGImage(width: width, height: height) { col, row in
            let wave = UInt8(((col * 7 + row * 3) % 11))
            if row < height / 2 {
                // Warm natural portrait skin tone
                return (220 - wave / 2, 174 - wave / 2, 146 - wave / 3, 255)
            }
            // Deep cobalt cloth tone
            return (48 + wave, 86 + wave, 152 + wave / 2, 255)
        }
    }

    static func shiftImageColors(
        _ image: CGImage,
        deltaR: Int,
        deltaG: Int,
        deltaB: Int
    ) throws -> CGImage {
        let width = image.width
        let height = image.height
        guard let srgb = CGColorSpace(name: CGColorSpace.sRGB) else {
            throw AITestFixtureError.contextCreationFailed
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
            throw AITestFixtureError.contextCreationFailed
        }

        for index in 0..<(width * height) {
            let offset = index * 4
            pixels[offset] = UInt8(min(255, max(0, Int(pixels[offset]) + deltaR)))
            pixels[offset + 1] = UInt8(min(255, max(0, Int(pixels[offset + 1]) + deltaG)))
            pixels[offset + 2] = UInt8(min(255, max(0, Int(pixels[offset + 2]) + deltaB)))
        }
        return try cgImageFromRGBA(pixels: pixels, width: width, height: height, colorSpace: srgb)
    }

    @discardableResult
    static func writePng(_ image: CGImage, at url: URL) throws -> URL {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        guard let dest = CGImageDestinationCreateWithURL(
            url as CFURL,
            UTType.png.identifier as CFString,
            1,
            nil
        ) else {
            throw AITestFixtureError.imageEncodingFailed(url)
        }
        CGImageDestinationAddImage(dest, image, nil)
        guard CGImageDestinationFinalize(dest) else {
            throw AITestFixtureError.imageEncodingFailed(url)
        }
        return url
    }

    static func loadCGImage(at url: URL) throws -> CGImage {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw AITestFixtureError.imageLoadFailed(url)
        }
        return image
    }

    static func cropRegion(_ image: CGImage, rect: CGRect) throws -> CGImage {
        guard let cropped = image.cropping(to: rect) else {
            throw AITestFixtureError.contextCreationFailed
        }
        return cropped
    }

    private static func buildRGBACGImage(
        width: Int,
        height: Int,
        pixelAt: (_ col: Int, _ row: Int) -> (UInt8, UInt8, UInt8, UInt8)
    ) throws -> CGImage {
        let safeW = max(1, width)
        let safeH = max(1, height)
        guard let srgb = CGColorSpace(name: CGColorSpace.sRGB) else {
            throw AITestFixtureError.contextCreationFailed
        }
        var pixels = [UInt8](repeating: 255, count: safeW * safeH * 4)
        for row in 0..<safeH {
            for col in 0..<safeW {
                let offset = (row * safeW + col) * 4
                let rgba = pixelAt(col, row)
                pixels[offset] = rgba.0
                pixels[offset + 1] = rgba.1
                pixels[offset + 2] = rgba.2
                pixels[offset + 3] = rgba.3
            }
        }
        return try cgImageFromRGBA(pixels: pixels, width: safeW, height: safeH, colorSpace: srgb)
    }

    private static func cgImageFromRGBA(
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
            throw AITestFixtureError.contextCreationFailed
        }
        return image
    }
}

actor TransferCallRecorder {
    private(set) var requestedURLs: [URL] = []

    func record(_ url: URL) {
        requestedURLs.append(url)
    }
}

struct MockModelTransferClient: ModelTransferClient {
    let payloadByURL: [URL: Data]
    let recorder: TransferCallRecorder

    init(payloadByURL: [URL: Data], recorder: TransferCallRecorder = TransferCallRecorder()) {
        self.payloadByURL = payloadByURL
        self.recorder = recorder
    }

    func downloadFile(
        from remoteURL: URL,
        to destinationURL: URL,
        expectedBytes: Int64?,
        onBytesReceived: @Sendable (_ received: Int64, _ total: Int64?) -> Void
    ) async throws {
        await recorder.record(remoteURL)
        guard let payload = payloadByURL[remoteURL] else {
            throw AIError.downloadFailed("No mock payload configured for \(remoteURL.absoluteString)")
        }
        let midpoint = payload.count / 2
        try FileManager.default.createDirectory(
            at: destinationURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try payload.write(to: destinationURL, options: .atomic)
        let total = expectedBytes ?? Int64(payload.count)
        onBytesReceived(Int64(midpoint), total)
        onBytesReceived(Int64(payload.count), total)
    }
}
