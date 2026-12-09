import CoreGraphics
import Foundation
import ImageIO
import PDFKit
import PrintCraftCore

/// Renders photo and PDF invitation slots (vector PDF draw, fast 300 DPI thumbnails, CoreImage edits).
enum PdfSlotContentRenderer {
    static func drawContent(
        item: OrderPhotoItem?,
        sourceURL: URL,
        isRotated90: Bool,
        targetRectPt: CGRect,
        cornerPt: CGFloat,
        outputColorSpace: PrintColorSpace,
        cmykProfileURL: URL?,
        targetDpi: Int,
        imagePipeline: CoreImageAdjustmentPipeline,
        pdfCache: inout (url: URL, document: PDFDocument)?,
        in pdfContext: CGContext
    ) throws {
        if let item, item.sourceKind == .pdfPage, !hasColorEdits(item) {
            try drawVectorPdfSlot(
                item: item, sourceURL: sourceURL, isRotated90: isRotated90,
                targetRectPt: targetRectPt, cornerPt: cornerPt, pdfCache: &pdfCache, in: pdfContext
            )
            return
        }

        if let item, item.sourceKind == .pdfPage || hasImageEdits(item) {
            let rendered = try renderViaCoreImage(
                item: item, sourceURL: sourceURL, isRotated90: isRotated90,
                targetRectPt: targetRectPt, targetDpi: targetDpi, imagePipeline: imagePipeline
            )
            let converted = try ColorSyncSoftProofing.convertForPrintOutput(
                rendered, outputColorSpace: outputColorSpace, iccProfileURL: cmykProfileURL
            )
            drawCGImage(
                converted, in: targetRectPt, cornerRadius: cornerPt,
                isRotated90: isRotated90, aspectFill: false, pdfContext: pdfContext
            )
            return
        }

        let longestPt = max(Double(targetRectPt.width), Double(targetRectPt.height))
        let maxPixel = max(1, Int(ceil(longestPt * (Double(targetDpi) / 72.0))))
        let decoded = try decodeUneditedThumbnail(at: sourceURL, maxPixelSize: maxPixel)
        let printReady = try ColorSyncSoftProofing.convertForPrintOutput(
            decoded, outputColorSpace: outputColorSpace, iccProfileURL: cmykProfileURL
        )
        drawCGImage(
            printReady, in: targetRectPt, cornerRadius: cornerPt,
            isRotated90: isRotated90, aspectFill: true, pdfContext: pdfContext
        )
    }

    static func drawSeasonalFrameOverlayIfPresent(
        frameStyleId: String?,
        trimRectPt: CGRect,
        cornerPt: CGFloat,
        isRotated90: Bool,
        in pdfContext: CGContext
    ) {
        guard let frameStyleId,
              let overlayImage = SeasonalFrameBundle.overlayCGImage(forFrameId: frameStyleId) else {
            return
        }
        drawCGImage(
            overlayImage,
            in: trimRectPt,
            cornerRadius: cornerPt,
            isRotated90: isRotated90,
            aspectFill: false,
            pdfContext: pdfContext
        )
    }
}

private extension PdfSlotContentRenderer {
    static func decodeUneditedThumbnail(at url: URL, maxPixelSize: Int) throws -> CGImage {
        let sourceOpts: [CFString: Any] = [kCGImageSourceShouldCache: false]
        guard let source = CGImageSourceCreateWithURL(url as CFURL, sourceOpts as CFDictionary),
              CGImageSourceGetCount(source) > 0 else {
            throw ImagePipelineError.unreadableSourceImage(url)
        }
        let thumbOpts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCache: false,
            kCGImageSourceShouldCacheImmediately: false,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbOpts as CFDictionary) else {
            throw ImagePipelineError.unreadableSourceImage(url)
        }
        return image
    }

    static func renderViaCoreImage(
        item: OrderPhotoItem,
        sourceURL: URL,
        isRotated90: Bool,
        targetRectPt: CGRect,
        targetDpi: Int,
        imagePipeline: CoreImageAdjustmentPipeline
    ) throws -> CGImage {
        let scale = Double(targetDpi) / 72.0
        let logicalWidthPt = isRotated90 ? Double(targetRectPt.height) : Double(targetRectPt.width)
        let logicalHeightPt = isRotated90 ? Double(targetRectPt.width) : Double(targetRectPt.height)
        let pixelSize = CGSize(
            width: max(1.0, ceil(logicalWidthPt * scale)),
            height: max(1.0, ceil(logicalHeightPt * scale))
        )
        return try imagePipeline.renderPreviewCGImage(
            item: item, sourceURL: sourceURL, targetPixelSize: pixelSize, softProofIccURL: nil
        )
    }

    static func drawVectorPdfSlot(
        item: OrderPhotoItem,
        sourceURL: URL,
        isRotated90: Bool,
        targetRectPt: CGRect,
        cornerPt: CGFloat,
        pdfCache: inout (url: URL, document: PDFDocument)?,
        in pdfContext: CGContext
    ) throws {
        let (page, boxType, displayRect) = try resolvePdfPage(
            sourceURL: sourceURL, pageIndex: item.pdfPageIndex ?? 0, pdfCache: &pdfCache
        )

        pdfContext.saveGState()
        PdfSheetOverlayRenderer.clipToRoundedRect(targetRectPt, cornerRadius: cornerPt, in: pdfContext)
        let logicalBox = applySlotRotationIfNeeded(
            isRotated90: isRotated90, targetRectPt: targetRectPt, in: pdfContext
        )

        let zoom = CGFloat(max(1.0, item.cropZoom))
        let baseScale = max(logicalBox.width / displayRect.width, logicalBox.height / displayRect.height) * zoom
        let slackX = max(0.0, displayRect.width * baseScale - logicalBox.width)
        let slackY = max(0.0, displayRect.height * baseScale - logicalBox.height)
        let originX = logicalBox.minX - slackX * CGFloat(item.cropX)
        let originY = logicalBox.minY - slackY * CGFloat(1.0 - item.cropY)

        pdfContext.translateBy(x: originX, y: originY)
        pdfContext.scaleBy(x: baseScale, y: baseScale)
        if displayRect.origin != .zero {
            pdfContext.translateBy(x: -displayRect.origin.x, y: -displayRect.origin.y)
        }
        page.draw(with: boxType, to: pdfContext)
        pdfContext.restoreGState()
    }

    static func resolvePdfPage(
        sourceURL: URL,
        pageIndex: Int,
        pdfCache: inout (url: URL, document: PDFDocument)?
    ) throws -> (PDFPage, PDFDisplayBox, CGRect) {
        let doc: PDFDocument
        if let cached = pdfCache, cached.url == sourceURL {
            doc = cached.document
        } else {
            guard let opened = PDFDocument(url: sourceURL), !opened.isLocked, opened.pageCount > 0 else {
                throw PdfExportError.unreadablePdfSource(sourceURL, pageIndex: pageIndex)
            }
            pdfCache = (sourceURL, opened)
            doc = opened
        }
        guard pageIndex >= 0, pageIndex < doc.pageCount, let page = doc.page(at: pageIndex) else {
            throw PdfExportError.unreadablePdfSource(sourceURL, pageIndex: pageIndex)
        }
        let mediaBox = page.bounds(for: .mediaBox)
        let cropBox = page.bounds(for: .cropBox)
        let boxType: PDFDisplayBox = (cropBox.width > 0.0 && cropBox.height > 0.0 && cropBox != mediaBox)
            ? .cropBox
            : .mediaBox
        let displayRect = page.bounds(for: boxType).applying(page.transform(for: boxType))
        guard displayRect.width > 0.0, displayRect.height > 0.0 else {
            throw PdfExportError.unreadablePdfSource(sourceURL, pageIndex: pageIndex)
        }
        return (page, boxType, displayRect)
    }

    static func drawCGImage(
        _ image: CGImage,
        in targetRectPt: CGRect,
        cornerRadius: CGFloat,
        isRotated90: Bool,
        aspectFill: Bool,
        pdfContext: CGContext
    ) {
        pdfContext.saveGState()
        PdfSheetOverlayRenderer.clipToRoundedRect(targetRectPt, cornerRadius: cornerRadius, in: pdfContext)
        let container = applySlotRotationIfNeeded(
            isRotated90: isRotated90, targetRectPt: targetRectPt, in: pdfContext
        )

        let drawRect: CGRect
        if aspectFill, image.width > 0, image.height > 0 {
            let imgAspect = CGFloat(image.width) / CGFloat(image.height)
            let boxAspect = container.width / max(1e-6, container.height)
            if imgAspect > boxAspect {
                let width = container.height * imgAspect
                drawRect = CGRect(
                    x: container.midX - width * 0.5, y: container.minY, width: width, height: container.height
                )
            } else {
                let height = container.width / max(1e-6, imgAspect)
                drawRect = CGRect(
                    x: container.minX, y: container.midY - height * 0.5, width: container.width, height: height
                )
            }
        } else {
            drawRect = container
        }

        pdfContext.interpolationQuality = .high
        pdfContext.draw(image, in: drawRect)
        pdfContext.restoreGState()
    }

    static func applySlotRotationIfNeeded(isRotated90: Bool, targetRectPt: CGRect, in context: CGContext) -> CGRect {
        guard isRotated90 else { return targetRectPt }
        context.translateBy(x: targetRectPt.maxX, y: targetRectPt.minY)
        context.rotate(by: .pi * 0.5)
        return CGRect(x: 0.0, y: 0.0, width: targetRectPt.height, height: targetRectPt.width)
    }

    static func hasImageEdits(_ item: OrderPhotoItem) -> Bool {
        abs(item.cropZoom - 1.0) > 1e-6 ||
            abs(item.cropX - 0.5) > 1e-6 ||
            abs(item.cropY - 0.5) > 1e-6 ||
            hasColorEdits(item)
    }

    static func hasColorEdits(_ item: OrderPhotoItem) -> Bool {
        abs(item.brightness) > 1e-6 ||
            abs(item.contrast) > 1e-6 ||
            abs(item.temperature) > 1e-6 ||
            item.colorPreset != .none
    }
}
