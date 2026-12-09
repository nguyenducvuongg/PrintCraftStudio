import CoreGraphics
import CoreText
import Foundation
import PrintCraftCore

/// Non-fatal calibration warnings detected from 4-edge printer offset measurements.
public enum CalibrationWarning: String, Sendable, Codable, Equatable, Hashable {
    case anisotropicFeedDrift
}

/// Errors thrown while generating a 1:1 millimeter margin calibration test sheet.
public enum CalibrationTestSheetError: Error, Sendable, Equatable, LocalizedError {
    case paperTooSmallForCalibrationInset(paperSize: PaperSize, widthMm: Double, heightMm: Double)
    case pdfContextCreationFailed(URL)

    public var errorDescription: String? {
        switch self {
        case .paperTooSmallForCalibrationInset(let paperSize, let widthMm, let heightMm):
            return "Paper \(paperSize.rawValue) (\(widthMm)x\(heightMm) mm) is too small for 15.0 mm inset."
        case .pdfContextCreationFailed(let url):
            return "Could not create calibration PDF context at '\(url.path)'."
        }
    }
}

/// Generates 1:1 15.0 mm inset calibration test sheets and evaluates 4-edge printer centering offsets.
public enum CalibrationTestSheetGenerator: Sendable {
    public static let referenceInsetMm: Double = 15.0
    public static let anisotropicDriftThresholdMm: Double = 1.0

    /// Computes rigid centering shift (`(R-L)/2`, `(T-B)/2`) and detects anisotropic paper feed drift.
    public static func evaluateCalibration(
        for config: PrinterConfiguration
    ) -> (shiftMm: CalibrationShiftMm, warnings: [CalibrationWarning]) {
        let shift = config.rigidCenteringShiftMm()
        var warnings: [CalibrationWarning] = []
        let horizontalDrift = abs(config.offsetLeftMm + config.offsetRightMm)
        let verticalDrift = abs(config.offsetTopMm + config.offsetBottomMm)
        if horizontalDrift > anisotropicDriftThresholdMm || verticalDrift > anisotropicDriftThresholdMm {
            warnings.append(.anisotropicFeedDrift)
        }
        return (shift, warnings)
    }

    /// Returns the 15.0 mm inset reference rectangle in Top-Left millimeter coordinates.
    public static func referenceRectMm(
        for paperDimensionsMm: SizeMm,
        paperSize: PaperSize = .custom
    ) throws -> RectMm {
        let doubleInset = referenceInsetMm * 2.0
        guard paperDimensionsMm.width > doubleInset + 1.0,
              paperDimensionsMm.height > doubleInset + 1.0 else {
            throw CalibrationTestSheetError.paperTooSmallForCalibrationInset(
                paperSize: paperSize,
                widthMm: paperDimensionsMm.width,
                heightMm: paperDimensionsMm.height
            )
        }
        return RectMm(
            xMm: referenceInsetMm,
            yMm: referenceInsetMm,
            width: paperDimensionsMm.width - doubleInset,
            height: paperDimensionsMm.height - doubleInset
        )
    }

    /// Generates a 1:1 calibration test sheet PDF at `outputPdfURL` with a 15.0 mm inset frame and mm ticks.
    @discardableResult
    public static func generate(
        paperSize: PaperSize,
        customPaperMm: SizeMm? = nil,
        outputPdfURL: URL
    ) throws -> URL {
        let paperDims = try PaperRegistry.resolveDimensions(
            for: paperSize,
            customDimensionsMm: customPaperMm
        )
        let refRectMm = try referenceRectMm(for: paperDims, paperSize: paperSize)

        try FileManager.default.createDirectory(
            at: outputPdfURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        var mediaBox = CGRect(
            x: 0.0,
            y: 0.0,
            width: UnitConverter.mmToPt(paperDims.width),
            height: UnitConverter.mmToPt(paperDims.height)
        )
        let auxInfo: [CFString: Any] = [
            kCGPDFContextTitle: "PrintCraft Studio Calibration Test Sheet" as CFString,
            kCGPDFContextCreator: "PrintCraft2DEngine" as CFString
        ]
        guard let pdfContext = CGContext(
            outputPdfURL as CFURL,
            mediaBox: &mediaBox,
            auxInfo as CFDictionary
        ) else {
            throw CalibrationTestSheetError.pdfContextCreationFailed(outputPdfURL)
        }

        autoreleasepool {
            let boxData = Data(bytes: &mediaBox, count: MemoryLayout<CGRect>.size) as CFData
            let pageInfo: [CFString: Any] = [
                kCGPDFContextMediaBox: boxData,
                kCGPDFContextTrimBox: boxData
            ]
            pdfContext.beginPDFPage(pageInfo as CFDictionary)
            drawTestSheet(
                in: pdfContext,
                paperSize: paperSize,
                paperDims: paperDims,
                refRectMm: refRectMm
            )
            pdfContext.endPDFPage()
        }
        pdfContext.closePDF()
        return outputPdfURL
    }
}

private extension CalibrationTestSheetGenerator {
    static func drawTestSheet(
        in context: CGContext,
        paperSize: PaperSize,
        paperDims: SizeMm,
        refRectMm: RectMm
    ) {
        let pageW = UnitConverter.mmToPt(paperDims.width)
        let pageH = UnitConverter.mmToPt(paperDims.height)

        context.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0)
        context.fill(CGRect(x: 0.0, y: 0.0, width: pageW, height: pageH))

        let refRectPt = CGRect(
            x: UnitConverter.mmToPt(refRectMm.minX),
            y: pageH - UnitConverter.mmToPt(refRectMm.maxY),
            width: UnitConverter.mmToPt(refRectMm.width),
            height: UnitConverter.mmToPt(refRectMm.height)
        )

        context.setStrokeColor(red: 0.08, green: 0.08, blue: 0.08, alpha: 1.0)
        context.setLineWidth(0.75)
        context.stroke(refRectPt)

        drawCornerAndCenterCrosshairs(in: context, refRectPt: refRectPt)
        drawMillimeterEdgeRulers(in: context, paperDims: paperDims, pageW: pageW, pageH: pageH)
        drawEdgeAndCenterLabels(
            in: context,
            paperSize: paperSize,
            paperDims: paperDims,
            refRectPt: refRectPt
        )
    }

    static func drawCornerAndCenterCrosshairs(in context: CGContext, refRectPt: CGRect) {
        let arm = CGFloat(UnitConverter.mmToPt(3.0))
        context.setLineWidth(0.5)
        context.setStrokeColor(red: 0.25, green: 0.25, blue: 0.25, alpha: 1.0)

        let midX = refRectPt.midX
        let midY = refRectPt.midY
        context.move(to: CGPoint(x: midX - arm, y: midY))
        context.addLine(to: CGPoint(x: midX + arm, y: midY))
        context.move(to: CGPoint(x: midX, y: midY - arm))
        context.addLine(to: CGPoint(x: midX, y: midY + arm))

        let corners = [
            CGPoint(x: refRectPt.minX, y: refRectPt.minY),
            CGPoint(x: refRectPt.maxX, y: refRectPt.minY),
            CGPoint(x: refRectPt.minX, y: refRectPt.maxY),
            CGPoint(x: refRectPt.maxX, y: refRectPt.maxY)
        ]
        for corner in corners {
            context.move(to: CGPoint(x: corner.x - arm, y: corner.y))
            context.addLine(to: CGPoint(x: corner.x + arm, y: corner.y))
            context.move(to: CGPoint(x: corner.x, y: corner.y - arm))
            context.addLine(to: CGPoint(x: corner.x, y: corner.y + arm))
        }
        context.strokePath()
    }

    static func drawMillimeterEdgeRulers(
        in context: CGContext,
        paperDims: SizeMm,
        pageW: CGFloat,
        pageH: CGFloat
    ) {
        let midX = pageW * 0.5
        let midY = pageH * 0.5
        context.setStrokeColor(red: 0.15, green: 0.15, blue: 0.15, alpha: 1.0)
        context.setLineWidth(0.35)

        let maxRulerMm = min(20, Int(floor(min(paperDims.width, paperDims.height) * 0.4)))
        for mmStep in 1...maxRulerMm {
            let offsetPt = CGFloat(UnitConverter.mmToPt(Double(mmStep)))
            let tickHalfLen = CGFloat(UnitConverter.mmToPt(mmStep.isMultiple(of: 5) ? 3.0 : 1.5))

            // Top edge (down from paper top) and Bottom edge (up from paper bottom)
            context.move(to: CGPoint(x: midX - tickHalfLen, y: pageH - offsetPt))
            context.addLine(to: CGPoint(x: midX + tickHalfLen, y: pageH - offsetPt))
            context.move(to: CGPoint(x: midX - tickHalfLen, y: offsetPt))
            context.addLine(to: CGPoint(x: midX + tickHalfLen, y: offsetPt))

            // Left edge (right from paper left) and Right edge (left from paper right)
            context.move(to: CGPoint(x: offsetPt, y: midY - tickHalfLen))
            context.addLine(to: CGPoint(x: offsetPt, y: midY + tickHalfLen))
            context.move(to: CGPoint(x: pageW - offsetPt, y: midY - tickHalfLen))
            context.addLine(to: CGPoint(x: pageW - offsetPt, y: midY + tickHalfLen))
        }
        context.strokePath()
    }

    static func drawEdgeAndCenterLabels(
        in context: CGContext,
        paperSize: PaperSize,
        paperDims: SizeMm,
        refRectPt: CGRect
    ) {
        let insetPt = CGFloat(UnitConverter.mmToPt(4.0))
        let topText = "TOP (Tren): 15.0 mm"
        let bottomText = "BOTTOM (Duoi): 15.0 mm"
        let leftText = "LEFT (Trai): 15.0 mm"
        let rightText = "RIGHT (Phai): 15.0 mm"

        drawTextLine(
            topText, in: context, fontSize: 8.5,
            anchor: CGPoint(x: refRectPt.midX, y: refRectPt.maxY - insetPt * 2.4), alignment: .center
        )
        drawTextLine(
            bottomText, in: context, fontSize: 8.5,
            anchor: CGPoint(x: refRectPt.midX, y: refRectPt.minY + insetPt * 1.4), alignment: .center
        )
        drawTextLine(
            leftText, in: context, fontSize: 8.0,
            anchor: CGPoint(x: refRectPt.minX + insetPt, y: refRectPt.midY + insetPt * 1.6), alignment: .leading
        )
        drawTextLine(
            rightText, in: context, fontSize: 8.0,
            anchor: CGPoint(x: refRectPt.maxX - insetPt, y: refRectPt.midY + insetPt * 1.6), alignment: .trailing
        )

        let dimsLabel = String(format: "%.1f x %.1f mm", paperDims.width, paperDims.height)
        drawTextLine(
            "PrintCraft Studio • 15.0 mm Calibration",
            in: context, fontSize: 10.0,
            anchor: CGPoint(x: refRectPt.midX, y: refRectPt.midY + 14.0), alignment: .center
        )
        drawTextLine(
            "\(paperSize.rawValue) (\(dimsLabel)) • Scale 1:1",
            in: context, fontSize: 8.5,
            anchor: CGPoint(x: refRectPt.midX, y: refRectPt.midY - 2.0), alignment: .center
        )
        drawTextLine(
            "offsetMm = measuredEdgeMm - 15.0 mm",
            in: context, fontSize: 7.5,
            anchor: CGPoint(x: refRectPt.midX, y: refRectPt.midY - 16.0), alignment: .center
        )
    }

    enum TextAlignment {
        case leading
        case center
        case trailing
    }

    static func drawTextLine(
        _ string: String,
        in context: CGContext,
        fontSize: CGFloat,
        anchor: CGPoint,
        alignment: TextAlignment
    ) {
        let font = CTFontCreateWithName("HelveticaNeue" as CFString, fontSize, nil)
        let color = CGColor(srgbRed: 0.1, green: 0.1, blue: 0.1, alpha: 1.0)
        let attrs: [CFString: Any] = [
            kCTFontAttributeName: font,
            kCTForegroundColorAttributeName: color
        ]
        guard let attrString = CFAttributedStringCreate(nil, string as CFString, attrs as CFDictionary) else {
            return
        }
        let line = CTLineCreateWithAttributedString(attrString)
        let width = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
        let originX: CGFloat
        switch alignment {
        case .leading:
            originX = anchor.x
        case .center:
            originX = anchor.x - width * 0.5
        case .trailing:
            originX = anchor.x - width
        }
        context.saveGState()
        context.textMatrix = .identity
        context.textPosition = CGPoint(x: originX, y: anchor.y)
        CTLineDraw(line, context)
        context.restoreGState()
    }
}
