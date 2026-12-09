import CoreGraphics
import Foundation
import PDFKit

/// Errors thrown while inspecting or rasterizing PDF documents.
public enum PdfExtractionError: Error, Sendable, Equatable, LocalizedError {
    case fileUnreadable(URL)
    case passwordProtected(URL)
    case emptyDocument(URL)
    case pageIndexOutOfBounds(index: Int, pageCount: Int)
    case renderFailed(pageIndex: Int)

    public var errorDescription: String? {
        switch self {
        case .fileUnreadable(let url):
            return "Could not open PDF document at '\(url.path)'."
        case .passwordProtected(let url):
            return "PDF document at '\(url.lastPathComponent)' is password-protected."
        case .emptyDocument(let url):
            return "PDF document at '\(url.lastPathComponent)' contains zero pages."
        case .pageIndexOutOfBounds(let index, let pageCount):
            return "PDF page index \(index) out of bounds for \(pageCount)-page document."
        case .renderFailed(let pageIndex):
            return "Failed to rasterize PDF page \(pageIndex)."
        }
    }
}

/// Normalized physical geometry metadata for a single PDF page.
public struct PdfPageDescriptor: Sendable, Codable, Equatable, Hashable {
    public let pageIndex: Int
    public let physicalSizePt: CGSize
    public let physicalSizeMm: SizeMm
    public let rotationDegrees: Int

    public init(
        pageIndex: Int,
        physicalSizePt: CGSize,
        physicalSizeMm: SizeMm,
        rotationDegrees: Int
    ) {
        self.pageIndex = pageIndex
        self.physicalSizePt = physicalSizePt
        self.physicalSizeMm = physicalSizeMm
        self.rotationDegrees = rotationDegrees
    }
}

/// Contract defined in `RenderAndPrintContract.md` for PDF inspection & thumbnail rendering.
public protocol PdfExtractionServiceProtocol: Sendable {
    func inspectPageCount(pdfURL: URL) throws -> Int
    func renderPageThumbnail(pdfURL: URL, pageIndex: Int, maxPixelDimension: Int) throws -> CGImage
}

/// Thread-safe `PDFKit` wrapper normalizing page crop boxes and page rotations.
public struct PdfPageExtractor: PdfExtractionServiceProtocol {
    public init() {}

    public func inspectPageCount(pdfURL: URL) throws -> Int {
        try openUnlockedDocument(at: pdfURL).pageCount
    }

    /// Inspects every page in `pdfURL`, returning rotation-normalized physical dimensions.
    public func inspectPages(pdfURL: URL) throws -> [PdfPageDescriptor] {
        let document = try openUnlockedDocument(at: pdfURL)
        return try (0..<document.pageCount).map { pageIndex in
            guard let page = document.page(at: pageIndex) else {
                throw PdfExtractionError.pageIndexOutOfBounds(index: pageIndex, pageCount: document.pageCount)
            }
            return descriptor(for: page, pageIndex: pageIndex)
        }
    }

    /// Inspects a single PDF page with rotation-normalized physical dimensions.
    public func inspectPage(pdfURL: URL, pageIndex: Int) throws -> PdfPageDescriptor {
        let document = try openUnlockedDocument(at: pdfURL)
        guard pageIndex >= 0, pageIndex < document.pageCount,
              let page = document.page(at: pageIndex) else {
            throw PdfExtractionError.pageIndexOutOfBounds(index: pageIndex, pageCount: document.pageCount)
        }
        return descriptor(for: page, pageIndex: pageIndex)
    }

    public func renderPageThumbnail(pdfURL: URL, pageIndex: Int, maxPixelDimension: Int) throws -> CGImage {
        let document = try openUnlockedDocument(at: pdfURL)
        guard pageIndex >= 0, pageIndex < document.pageCount,
              let page = document.page(at: pageIndex) else {
            throw PdfExtractionError.pageIndexOutOfBounds(index: pageIndex, pageCount: document.pageCount)
        }
        return try renderPage(page, pageIndex: pageIndex, maxPixelDimension: maxPixelDimension)
    }

    /// Opens `pdfURL` once and streams page descriptors + thumbnails while draining `autoreleasepool` per page.
    func extractPages(
        pdfURL: URL,
        thumbnailMaxPixelDimension: Int,
        onBeforePages: () -> Bool,
        onPage: (PdfPageDescriptor, CGImage?) -> Void
    ) throws {
        let document = try openUnlockedDocument(at: pdfURL)
        guard onBeforePages() else { return }

        for pageIndex in 0..<document.pageCount {
            autoreleasepool {
                guard let page = document.page(at: pageIndex) else {
                    return
                }
                let desc = descriptor(for: page, pageIndex: pageIndex)
                let thumb = try? renderPage(
                    page,
                    pageIndex: pageIndex,
                    maxPixelDimension: thumbnailMaxPixelDimension
                )
                onPage(desc, thumb)
            }
        }
    }

    private func renderPage(_ page: PDFPage, pageIndex: Int, maxPixelDimension: Int) throws -> CGImage {
        let (boxType, displayRect) = normalizedBox(for: page)
        guard displayRect.width > 0.0, displayRect.height > 0.0 else {
            throw PdfExtractionError.renderFailed(pageIndex: pageIndex)
        }

        let targetMax = CGFloat(max(1, maxPixelDimension))
        let longestSide = max(displayRect.width, displayRect.height)
        let scale = targetMax / longestSide
        let pixelWidth = max(1, Int((displayRect.width * scale).rounded()))
        let pixelHeight = max(1, Int((displayRect.height * scale).rounded()))

        guard let srgb = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                  data: nil,
                  width: pixelWidth,
                  height: pixelHeight,
                  bitsPerComponent: 8,
                  bytesPerRow: 0,
                  space: srgb,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else {
            throw PdfExtractionError.renderFailed(pageIndex: pageIndex)
        }

        context.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0)
        context.fill(CGRect(x: 0, y: 0, width: pixelWidth, height: pixelHeight))
        context.saveGState()
        context.scaleBy(
            x: CGFloat(pixelWidth) / displayRect.width,
            y: CGFloat(pixelHeight) / displayRect.height
        )
        if displayRect.origin != .zero {
            context.translateBy(x: -displayRect.origin.x, y: -displayRect.origin.y)
        }
        page.draw(with: boxType, to: context)
        context.restoreGState()

        guard let image = context.makeImage() else {
            throw PdfExtractionError.renderFailed(pageIndex: pageIndex)
        }
        return image
    }

    private func openUnlockedDocument(at pdfURL: URL) throws -> PDFDocument {
        guard FileManager.default.fileExists(atPath: pdfURL.path),
              let document = PDFDocument(url: pdfURL) else {
            throw PdfExtractionError.fileUnreadable(pdfURL)
        }
        if document.isLocked {
            throw PdfExtractionError.passwordProtected(pdfURL)
        }
        guard document.pageCount > 0 else {
            throw PdfExtractionError.emptyDocument(pdfURL)
        }
        return document
    }

    private func descriptor(for page: PDFPage, pageIndex: Int) -> PdfPageDescriptor {
        let (_, displayRect) = normalizedBox(for: page)
        let sizePt = displayRect.size
        let sizeMm = SizeMm(
            width: UnitConverter.ptToMm(Double(sizePt.width)),
            height: UnitConverter.ptToMm(Double(sizePt.height))
        )
        let normalizedRotation = ((page.rotation % 360) + 360) % 360
        return PdfPageDescriptor(
            pageIndex: pageIndex,
            physicalSizePt: sizePt,
            physicalSizeMm: sizeMm,
            rotationDegrees: normalizedRotation
        )
    }

    private func normalizedBox(for page: PDFPage) -> (PDFDisplayBox, CGRect) {
        let rawCrop = page.bounds(for: .cropBox)
        let boxType: PDFDisplayBox = (rawCrop.width > 0.0 && rawCrop.height > 0.0) ? .cropBox : .mediaBox
        let rawBounds = page.bounds(for: boxType)
        let transform = page.transform(for: boxType)
        let transformed = rawBounds.applying(transform)
        return (boxType, transformed)
    }
}
