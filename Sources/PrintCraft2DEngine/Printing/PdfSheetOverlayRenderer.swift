import CoreGraphics
import CoreText
import Foundation
import PrintCraftCore

/// Renders sheet cut marks (with dual-tone halo & slot punch-out), bleed clamping, and non-overlapping margin labels.
enum PdfSheetOverlayRenderer {
    private static let minLabelMarginMm: Double = 4.0

    struct FittedLabelLine {
        let line: CTLine
        let widthPt: CGFloat
        let heightPt: CGFloat
        let ascent: CGFloat
        let descent: CGFloat
    }

    static func clampedBleedRectMm(
        forIndex idx: Int,
        in slots: [PlacedPhotoSlot],
        paperDims: SizeMm
    ) -> RectMm {
        let slot = slots[idx]
        let frame = slot.frameMm
        var minX = max(0.0, min(frame.minX, slot.bleedFrameMm.minX))
        var maxX = min(paperDims.width, max(frame.maxX, slot.bleedFrameMm.maxX))
        var minY = max(0.0, min(frame.minY, slot.bleedFrameMm.minY))
        var maxY = min(paperDims.height, max(frame.maxY, slot.bleedFrameMm.maxY))

        for (otherIdx, other) in slots.enumerated() where otherIdx != idx {
            let otherFrame = other.frameMm
            if otherFrame.minY < maxY - 1e-6 && otherFrame.maxY > minY + 1e-6 {
                if otherFrame.minX >= frame.maxX - 1e-6 {
                    maxX = min(maxX, (frame.maxX + otherFrame.minX) * 0.5)
                } else if otherFrame.maxX <= frame.minX + 1e-6 {
                    minX = max(minX, (otherFrame.maxX + frame.minX) * 0.5)
                }
            }
            if otherFrame.minX < maxX - 1e-6 && otherFrame.maxX > minX + 1e-6 {
                if otherFrame.minY >= frame.maxY - 1e-6 {
                    maxY = min(maxY, (frame.maxY + otherFrame.minY) * 0.5)
                } else if otherFrame.maxY <= frame.minY + 1e-6 {
                    minY = max(minY, (otherFrame.maxY + frame.minY) * 0.5)
                }
            }
        }
        return RectMm(xMm: minX, yMm: minY, width: max(0.0, maxX - minX), height: max(0.0, maxY - minY))
    }

    static func drawCutMarks(
        _ segments: [CutMarkSegmentMm],
        slots: [PlacedPhotoSlot],
        paperDims: SizeMm,
        options: PdfRenderOptions,
        in pdfContext: CGContext
    ) {
        guard !segments.isEmpty else { return }
        let pageW = CGFloat(UnitConverter.mmToPt(paperDims.width))
        let pageH = CGFloat(UnitConverter.mmToPt(paperDims.height))

        pdfContext.saveGState()
        clipExcludingSlotInteriors(slots: slots, paperDims: paperDims, pageW: pageW, pageH: pageH, in: pdfContext)

        let segmentsPath = CGMutablePath()
        for segment in segments {
            let p0 = CGPoint(
                x: UnitConverter.mmToPt(segment.startMm.xMm),
                y: pageH - CGFloat(UnitConverter.mmToPt(segment.startMm.yMm))
            )
            let p1 = CGPoint(
                x: UnitConverter.mmToPt(segment.endMm.xMm),
                y: pageH - CGFloat(UnitConverter.mmToPt(segment.endMm.yMm))
            )
            segmentsPath.move(to: p0)
            segmentsPath.addLine(to: p1)
        }

        let thickness = CGFloat(options.cutLineThicknessPt)
        pdfContext.setLineCap(.butt)
        if options.cutLineContrastMode == .highContrastDualTone {
            strokePath(segmentsPath, color: (1.0, 1.0, 1.0, 0.92), width: thickness + 1.2, in: pdfContext)
            strokePath(segmentsPath, color: (0.1, 0.1, 0.1, 1.0), width: thickness, in: pdfContext)
        } else {
            strokePath(segmentsPath, color: (0.25, 0.25, 0.25, 1.0), width: thickness, in: pdfContext)
        }
        pdfContext.restoreGState()
    }

    static func drawMarginCutLabelIfFits(
        sheet: LayoutSheet,
        totalSheets: Int,
        clampedBleeds: [RectMm],
        options: PdfRenderOptions,
        in pdfContext: CGContext,
        overlappedSlot: inout Bool,
        warnings: inout [PdfExportWarning]
    ) {
        let paper = sheet.paperDimensionsMm
        guard let stripMm = findSafeMarginStripMm(paper: paper, slots: sheet.slots, bleeds: clampedBleeds) else {
            if !sheet.slots.isEmpty {
                warnings.append(PdfExportWarning(
                    code: .marginTooNarrowForCutLabels,
                    sheetIndex: sheet.sheetIndex,
                    message: "Margins under 4.0 mm; omitted margin cut label to avoid photo overlap."
                ))
            }
            return
        }

        let stripPt = pdfRect(from: stripMm, paperHeightMm: paper.height)
        guard let fitted = buildFittedLabel(
            sheet: sheet,
            totalSheets: totalSheets,
            orderLabel: options.orderLabel,
            maxSizePt: stripPt.size
        ) else {
            return
        }

        let originX = stripPt.midX - fitted.widthPt * 0.5
        let originY = stripPt.midY - (fitted.ascent - fitted.descent) * 0.5
        let labelBoundsMm = RectMm(
            xMm: UnitConverter.ptToMm(Double(originX)),
            yMm: paper.height - UnitConverter.ptToMm(Double(originY + fitted.ascent)),
            width: UnitConverter.ptToMm(Double(fitted.widthPt)),
            height: UnitConverter.ptToMm(Double(fitted.heightPt))
        )
        let overlapsSlot = zip(sheet.slots, clampedBleeds).contains { slot, bleed in
            labelBoundsMm.intersects(slot.frameMm) || labelBoundsMm.intersects(bleed)
        }
        if overlapsSlot {
            overlappedSlot = true
            return
        }

        pdfContext.saveGState()
        pdfContext.clip(to: stripPt)
        pdfContext.textMatrix = .identity
        pdfContext.textPosition = CGPoint(x: originX, y: originY)
        CTLineDraw(fitted.line, pdfContext)
        pdfContext.restoreGState()
    }

    static func pdfRect(from rect: RectMm, paperHeightMm: Double) -> CGRect {
        let pageHeightPt = UnitConverter.mmToPt(paperHeightMm)
        return CGRect(
            x: UnitConverter.mmToPt(rect.minX),
            y: pageHeightPt - UnitConverter.mmToPt(rect.maxY),
            width: UnitConverter.mmToPt(rect.width),
            height: UnitConverter.mmToPt(rect.height)
        )
    }

    static func clipToRoundedRect(_ rect: CGRect, cornerRadius: CGFloat, in context: CGContext) {
        let clampedR = min(cornerRadius, min(rect.width, rect.height) * 0.5)
        if clampedR > 0.01 {
            let path = CGPath(roundedRect: rect, cornerWidth: clampedR, cornerHeight: clampedR, transform: nil)
            context.addPath(path)
            context.clip()
        } else {
            context.clip(to: rect)
        }
    }

    static func fillRoundedRect(
        _ rect: CGRect,
        cornerRadius: CGFloat,
        color: (CGFloat, CGFloat, CGFloat, CGFloat),
        in context: CGContext
    ) {
        context.saveGState()
        context.setFillColor(red: color.0, green: color.1, blue: color.2, alpha: color.3)
        let clampedR = min(cornerRadius, min(rect.width, rect.height) * 0.5)
        if clampedR > 0.01 {
            let path = CGPath(roundedRect: rect, cornerWidth: clampedR, cornerHeight: clampedR, transform: nil)
            context.addPath(path)
            context.fillPath()
        } else {
            context.fill(rect)
        }
        context.restoreGState()
    }
}

private extension PdfSheetOverlayRenderer {
    static func clipExcludingSlotInteriors(
        slots: [PlacedPhotoSlot],
        paperDims: SizeMm,
        pageW: CGFloat,
        pageH: CGFloat,
        in pdfContext: CGContext
    ) {
        let clipPath = CGMutablePath()
        clipPath.addRect(CGRect(x: -50.0, y: -50.0, width: pageW + 100.0, height: pageH + 100.0))
        for slot in slots {
            let trimPt = pdfRect(from: slot.frameMm, paperHeightMm: paperDims.height)
            let insetPt = trimPt.insetBy(dx: 0.05, dy: 0.05)
            if insetPt.width > 0.0, insetPt.height > 0.0 {
                clipPath.addRect(insetPt)
            }
        }
        pdfContext.addPath(clipPath)
        pdfContext.clip(using: .evenOdd)
    }

    static func strokePath(
        _ path: CGPath,
        color: (CGFloat, CGFloat, CGFloat, CGFloat),
        width: CGFloat,
        in context: CGContext
    ) {
        context.addPath(path)
        context.setStrokeColor(red: color.0, green: color.1, blue: color.2, alpha: color.3)
        context.setLineWidth(width)
        context.strokePath()
    }

    static func findSafeMarginStripMm(paper: SizeMm, slots: [PlacedPhotoSlot], bleeds: [RectMm]) -> RectMm? {
        if slots.isEmpty {
            guard paper.height >= minLabelMarginMm else { return nil }
            return RectMm(xMm: 0.0, yMm: paper.height - minLabelMarginMm, width: paper.width, height: minLabelMarginMm)
        }
        let occupied = zip(slots, bleeds).map { slot, bleed in
            RectMm(
                xMm: min(slot.frameMm.minX, bleed.minX),
                yMm: min(slot.frameMm.minY, bleed.minY),
                width: max(slot.frameMm.maxX, bleed.maxX) - min(slot.frameMm.minX, bleed.minX),
                height: max(slot.frameMm.maxY, bleed.maxY) - min(slot.frameMm.minY, bleed.minY)
            )
        }
        let topClear = occupied.map(\.minY).min() ?? paper.height
        let bottomMaxY = occupied.map(\.maxY).max() ?? 0.0
        let bottomClear = paper.height - bottomMaxY

        if bottomClear >= minLabelMarginMm {
            return RectMm(xMm: 0.0, yMm: bottomMaxY, width: paper.width, height: bottomClear)
        }
        if topClear >= minLabelMarginMm {
            return RectMm(xMm: 0.0, yMm: 0.0, width: paper.width, height: topClear)
        }
        return nil
    }

    static func buildFittedLabel(
        sheet: LayoutSheet,
        totalSheets: Int,
        orderLabel: String?,
        maxSizePt: CGSize
    ) -> FittedLabelLine? {
        let font = CTFontCreateWithName("HelveticaNeue" as CFString, 6.5, nil)
        let color = CGColor(srgbRed: 0.22, green: 0.22, blue: 0.22, alpha: 1.0)
        let attrs: [CFString: Any] = [kCTFontAttributeName: font, kCTForegroundColorAttributeName: color]

        let paperText = String(format: "%.0fx%.0f mm", sheet.paperDimensionsMm.width, sheet.paperDimensionsMm.height)
        var parts = ["To \(sheet.sheetIndex + 1)/\(totalSheets)", paperText, "\(sheet.straightCutLineCount) nhat cat"]
        if let label = orderLabel, !label.isEmpty {
            parts.append(label)
        } else {
            let origins = Set(sheet.slots.compactMap(\.originOrderId)).sorted()
            if !origins.isEmpty { parts.append(origins.prefix(3).joined(separator: ",")) }
        }
        let fullText = parts.joined(separator: " • ")
        let compactText = "To \(sheet.sheetIndex + 1)/\(totalSheets) • \(sheet.straightCutLineCount) nhat cat"

        for candidate in [fullText, compactText] {
            guard let attrStr = CFAttributedStringCreate(nil, candidate as CFString, attrs as CFDictionary) else {
                continue
            }
            let line = CTLineCreateWithAttributedString(attrStr)
            var ascent: CGFloat = 0.0
            var descent: CGFloat = 0.0
            let widthPt = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, nil))
            let heightPt = ascent + descent
            if widthPt + 8.0 <= maxSizePt.width, heightPt + 1.0 <= maxSizePt.height {
                return FittedLabelLine(
                    line: line, widthPt: widthPt, heightPt: heightPt, ascent: ascent, descent: descent
                )
            }
        }
        return nil
    }
}
