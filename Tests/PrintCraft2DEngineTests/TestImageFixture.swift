import CoreGraphics
import Foundation
import ImageIO
import PDFKit
import UniformTypeIdentifiers

enum TestImageFixtureError: Error {
    case cgContextCreationFailed
    case imageEncodingFailed(URL)
    case pdfCreationFailed(URL)
    case iccProfileUnavailable
}

enum TestImageFixture {
    @discardableResult
    static func writePng(
        at url: URL,
        width: Int,
        height: Int,
        solidRgb: (UInt8, UInt8, UInt8)? = nil,
        solidRgba: (UInt8, UInt8, UInt8, UInt8)? = nil,
        quadrantColors: Bool = false
    ) throws -> URL {
        let image = try makePatternCGImage(
            width: width,
            height: height,
            solidRgb: solidRgb,
            solidRgba: solidRgba,
            quadrantColors: quadrantColors
        )
        try writeCGImage(image, at: url, type: UTType.png.identifier, properties: nil)
        return url
    }

    @discardableResult
    static func writeJpeg(
        at url: URL,
        width: Int,
        height: Int,
        solidRgb: (UInt8, UInt8, UInt8)? = nil,
        quadrantColors: Bool = false,
        orientation: Int? = nil,
        quality: Double = 0.85
    ) throws -> URL {
        let image = try makePatternCGImage(
            width: width,
            height: height,
            solidRgb: solidRgb,
            solidRgba: nil,
            quadrantColors: quadrantColors
        )
        var props: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: quality
        ]
        if let orientation {
            props[kCGImagePropertyOrientation] = orientation
        }
        try writeCGImage(image, at: url, type: UTType.jpeg.identifier, properties: props as CFDictionary)
        return url
    }

    @discardableResult
    static func writePdf(
        at url: URL,
        pageSizesPt: [CGSize],
        rotations: [Int]? = nil,
        password: String? = nil
    ) throws -> URL {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let data = NSMutableData()
        guard let consumer = CGDataConsumer(data: data as CFMutableData) else {
            throw TestImageFixtureError.pdfCreationFailed(url)
        }
        var defaultBox = CGRect(origin: .zero, size: pageSizesPt.first ?? CGSize(width: 200, height: 300))
        guard let pdfContext = CGContext(consumer: consumer, mediaBox: &defaultBox, nil) else {
            throw TestImageFixtureError.pdfCreationFailed(url)
        }

        for (index, size) in pageSizesPt.enumerated() {
            var mediaBox = CGRect(origin: .zero, size: size)
            let boxData = Data(bytes: &mediaBox, count: MemoryLayout<CGRect>.size) as CFData
            pdfContext.beginPDFPage([kCGPDFContextMediaBox: boxData] as CFDictionary)
            // Bottom half blue, top half red (in PDF bottom-up coordinates)
            pdfContext.setFillColor(red: 0.0, green: 0.0, blue: 1.0, alpha: 1.0)
            pdfContext.fill(CGRect(x: 0, y: 0, width: size.width, height: size.height * 0.5))
            pdfContext.setFillColor(red: 1.0, green: 0.0, blue: 0.0, alpha: 1.0)
            pdfContext.fill(CGRect(x: 0, y: size.height * 0.5, width: size.width, height: size.height * 0.5))
            // Corner marker square in top-left of unrotated page for index parity
            let shade = CGFloat((index % 3) + 1) * 0.25
            pdfContext.setFillColor(red: shade, green: 1.0, blue: shade, alpha: 1.0)
            pdfContext.fill(CGRect(x: 0, y: size.height * 0.75, width: size.width * 0.25, height: size.height * 0.25))
            pdfContext.endPDFPage()
        }
        pdfContext.closePDF()

        guard let document = PDFDocument(data: data as Data) else {
            throw TestImageFixtureError.pdfCreationFailed(url)
        }
        if let rotations {
            for (index, angle) in rotations.enumerated() where index < document.pageCount {
                document.page(at: index)?.rotation = angle
            }
        }

        var writeOptions: [PDFDocumentWriteOption: Any] = [:]
        if let password {
            writeOptions[.userPasswordOption] = password
            writeOptions[.ownerPasswordOption] = password
        }
        guard document.write(to: url, withOptions: writeOptions) else {
            throw TestImageFixtureError.pdfCreationFailed(url)
        }
        return url
    }

    @discardableResult
    static func writeGenericCMYKProfile(at url: URL) throws -> URL {
        guard let cmykSpace = CGColorSpace(name: CGColorSpace.genericCMYK),
              let iccData = cmykSpace.copyICCData() as Data? else {
            throw TestImageFixtureError.iccProfileUnavailable
        }
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try iccData.write(to: url, options: .atomic)
        return url
    }

    @discardableResult
    static func writeCorruptFile(
        at url: URL,
        contents: Data = Data("not-a-valid-media-payload".utf8)
    ) throws -> URL {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try contents.write(to: url, options: .atomic)
        return url
    }

    static func pixelRGBA(in image: CGImage, x: Int, y: Int) throws -> (r: UInt8, g: UInt8, b: UInt8, a: UInt8) {
        let clampedX = max(0, min(image.width - 1, x))
        let clampedY = max(0, min(image.height - 1, y))
        guard let srgb = CGColorSpace(name: CGColorSpace.sRGB) else {
            throw TestImageFixtureError.cgContextCreationFailed
        }
        var pixels = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let bytesPerRow = image.width * 4
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        let created = pixels.withUnsafeMutableBytes { rawBuffer -> Bool in
            guard let baseAddress = rawBuffer.baseAddress,
                  let context = CGContext(
                      data: baseAddress,
                      width: image.width,
                      height: image.height,
                      bitsPerComponent: 8,
                      bytesPerRow: bytesPerRow,
                      space: srgb,
                      bitmapInfo: bitmapInfo
                  ) else {
                return false
            }
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        guard created else {
            throw TestImageFixtureError.cgContextCreationFailed
        }
        let offset = (clampedY * image.width + clampedX) * 4
        return (pixels[offset], pixels[offset + 1], pixels[offset + 2], pixels[offset + 3])
    }

    private static func makePatternCGImage(
        width: Int,
        height: Int,
        solidRgb: (UInt8, UInt8, UInt8)?,
        solidRgba: (UInt8, UInt8, UInt8, UInt8)?,
        quadrantColors: Bool
    ) throws -> CGImage {
        let safeW = max(1, width)
        let safeH = max(1, height)
        guard let srgb = CGColorSpace(name: CGColorSpace.sRGB) else {
            throw TestImageFixtureError.cgContextCreationFailed
        }
        var pixels = [UInt8](repeating: 255, count: safeW * safeH * 4)
        fillPixels(
            &pixels,
            width: safeW,
            height: safeH,
            solidRgb: solidRgb,
            solidRgba: solidRgba,
            quadrantColors: quadrantColors
        )
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        let image: CGImage? = pixels.withUnsafeMutableBytes { rawBuffer in
            guard let base = rawBuffer.baseAddress,
                  let context = CGContext(
                      data: base,
                      width: safeW,
                      height: safeH,
                      bitsPerComponent: 8,
                      bytesPerRow: safeW * 4,
                      space: srgb,
                      bitmapInfo: bitmapInfo
                  ) else {
                return nil
            }
            return context.makeImage()
        }
        guard let image else {
            throw TestImageFixtureError.cgContextCreationFailed
        }
        return image
    }

    private static func fillPixels(
        _ pixels: inout [UInt8],
        width: Int,
        height: Int,
        solidRgb: (UInt8, UInt8, UInt8)?,
        solidRgba: (UInt8, UInt8, UInt8, UInt8)?,
        quadrantColors: Bool
    ) {
        for row in 0..<height {
            for col in 0..<width {
                let offset = (row * width + col) * 4
                let (red, green, blue, alpha) = colorAt(
                    col: col,
                    row: row,
                    width: width,
                    height: height,
                    solidRgb: solidRgb,
                    solidRgba: solidRgba,
                    quadrantColors: quadrantColors
                )
                pixels[offset] = red
                pixels[offset + 1] = green
                pixels[offset + 2] = blue
                pixels[offset + 3] = alpha
            }
        }
    }

    private static func colorAt(
        col: Int,
        row: Int,
        width: Int,
        height: Int,
        solidRgb: (UInt8, UInt8, UInt8)?,
        solidRgba: (UInt8, UInt8, UInt8, UInt8)?,
        quadrantColors: Bool
    ) -> (UInt8, UInt8, UInt8, UInt8) {
        if let solidRgba {
            let factor = Double(solidRgba.3) / 255.0
            return (
                UInt8((Double(solidRgba.0) * factor).rounded()),
                UInt8((Double(solidRgba.1) * factor).rounded()),
                UInt8((Double(solidRgba.2) * factor).rounded()),
                solidRgba.3
            )
        }
        if let solidRgb {
            return (solidRgb.0, solidRgb.1, solidRgb.2, 255)
        }
        if quadrantColors {
            let rightHalf = col >= width / 2
            let bottomHalf = row >= height / 2
            switch (rightHalf, bottomHalf) {
            case (false, false): return (235, 30, 30, 255)   // Top-left: Red
            case (true, false): return (30, 220, 40, 255)    // Top-right: Green
            case (false, true): return (30, 60, 235, 255)    // Bottom-left: Blue
            case (true, true): return (240, 220, 30, 255)    // Bottom-right: Yellow
            }
        }
        let rVal = UInt8((col * 255) / max(1, width - 1))
        let gVal = UInt8((row * 255) / max(1, height - 1))
        let bVal = UInt8(((col ^ row) & 0x7F) + 64)
        return (rVal, gVal, bVal, 255)
    }

    private static func writeCGImage(
        _ image: CGImage,
        at url: URL,
        type: String,
        properties: CFDictionary?
    ) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, type as CFString, 1, nil) else {
            throw TestImageFixtureError.imageEncodingFailed(url)
        }
        CGImageDestinationAddImage(dest, image, properties)
        guard CGImageDestinationFinalize(dest) else {
            throw TestImageFixtureError.imageEncodingFailed(url)
        }
    }
}
