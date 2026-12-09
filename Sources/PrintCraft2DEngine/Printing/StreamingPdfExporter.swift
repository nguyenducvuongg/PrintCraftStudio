import CoreGraphics
import Foundation
import PDFKit
import PrintCraftCore

/// Streams print-ready 300 DPI PDFs with `CGImageSource` thumbnail downsampling inside per-page/slot `autoreleasepool`.
public struct StreamingPdfExporter: PdfExportServiceProtocol {
    private let renderOptions: PdfRenderOptions
    private let imagePipeline: CoreImageAdjustmentPipeline

    public init(
        renderOptions: PdfRenderOptions = PdfRenderOptions(),
        imagePipeline: CoreImageAdjustmentPipeline = CoreImageAdjustmentPipeline()
    ) {
        self.renderOptions = renderOptions
        self.imagePipeline = imagePipeline
    }

    public func exportLayoutToPdf(
        layout: LayoutResult,
        itemsById: [String: OrderPhotoItem],
        resolvedSourceURLs: [String: URL],
        printerConfig: PrinterConfiguration?,
        applyPrinterCalibration: Bool,
        outputPdfURL: URL,
        targetDpi: Int,
        onProgress: @Sendable (PdfExportProgress) -> Void
    ) async throws -> PdfExportSummary {
        try validateInputs(layout: layout, targetDpi: targetDpi)
        try FileManager.default.createDirectory(
            at: outputPdfURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        var warnings: [PdfExportWarning] = []
        let outputColorSpace = printerConfig?.outputColorSpace ?? .srgb
        let cmykProfile = resolveCMYKProfileIfNeeded(
            outputColorSpace: outputColorSpace, printerConfig: printerConfig, warnings: &warnings
        )
        let (appliedShift, calibrationWarnings) = resolveCalibration(
            printerConfig: printerConfig, applyPrinterCalibration: applyPrinterCalibration, warnings: &warnings
        )
        let pdfContext = try openPdfContext(
            at: outputPdfURL, firstSheet: layout.sheets[0],
            outputColorSpace: outputColorSpace, cmykColorSpace: cmykProfile.colorSpace
        )

        let state = try streamAllSheets(
            layout: layout, itemsById: itemsById, resolvedSourceURLs: resolvedSourceURLs,
            outputColorSpace: outputColorSpace, cmykProfileURL: cmykProfile.url,
            appliedShift: appliedShift, targetDpi: targetDpi,
            into: pdfContext, warnings: &warnings, onProgress: onProgress
        )
        pdfContext.closePDF()

        return PdfExportSummary(
            outputPdfURL: outputPdfURL,
            pageCount: layout.sheets.count,
            renderedSlotCount: state.renderedSlots,
            appliedShiftMm: appliedShift,
            outputColorSpace: outputColorSpace,
            targetDpi: targetDpi,
            marginLabelsOverlapAnyPhotoSlot: state.marginLabelOverlappedSlot,
            calibrationWarnings: calibrationWarnings,
            warnings: warnings
        )
    }
}

private extension StreamingPdfExporter {
    struct ExportRunState {
        let totalPhotos: Int
        var renderedSlots: Int = 0
        var marginLabelOverlappedSlot: Bool = false
    }

    struct SheetRenderContext {
        let sheet: LayoutSheet
        let totalSheets: Int
        let cutSegments: [CutMarkSegmentMm]
        let itemsById: [String: OrderPhotoItem]
        let resolvedSourceURLs: [String: URL]
        let outputColorSpace: PrintColorSpace
        let cmykProfileURL: URL?
        let appliedShiftMm: CalibrationShiftMm
        let targetDpi: Int
    }

    func streamAllSheets(
        layout: LayoutResult,
        itemsById: [String: OrderPhotoItem],
        resolvedSourceURLs: [String: URL],
        outputColorSpace: PrintColorSpace,
        cmykProfileURL: URL?,
        appliedShift: CalibrationShiftMm,
        targetDpi: Int,
        into pdfContext: CGContext,
        warnings: inout [PdfExportWarning],
        onProgress: @Sendable (PdfExportProgress) -> Void
    ) throws -> ExportRunState {
        var state = ExportRunState(totalPhotos: max(1, layout.totalPlacedPhotos))
        for (sheetPos, sheet) in layout.sheets.enumerated() {
            try Task.checkCancellation()
            try autoreleasepool {
                let cutSegments = sheetPos < layout.cutMarksPerSheet.count ? layout.cutMarksPerSheet[sheetPos] : []
                let context = SheetRenderContext(
                    sheet: sheet, totalSheets: layout.sheets.count, cutSegments: cutSegments,
                    itemsById: itemsById, resolvedSourceURLs: resolvedSourceURLs,
                    outputColorSpace: outputColorSpace, cmykProfileURL: cmykProfileURL,
                    appliedShiftMm: appliedShift, targetDpi: targetDpi
                )
                try renderSheet(context, into: pdfContext, state: &state, warnings: &warnings)
            }
            onProgress(PdfExportProgress(
                completedSheets: sheetPos + 1,
                totalSheets: layout.sheets.count,
                completedPhotos: state.renderedSlots,
                totalPhotos: state.totalPhotos,
                fractionCompleted: Double(sheetPos + 1) / Double(layout.sheets.count),
                currentSheetIndex: sheet.sheetIndex
            ))
        }
        return state
    }

    func validateInputs(layout: LayoutResult, targetDpi: Int) throws {
        guard !layout.sheets.isEmpty else {
            throw PdfExportError.emptyLayout
        }
        guard (72...2400).contains(targetDpi) else {
            throw PdfExportError.invalidTargetDpi(targetDpi)
        }
        for sheet in layout.sheets {
            let dims = sheet.paperDimensionsMm
            guard dims.width.isFinite, dims.height.isFinite, dims.width > 0.0, dims.height > 0.0 else {
                throw PdfExportError.invalidPaperDimensions(widthMm: dims.width, heightMm: dims.height)
            }
        }
    }

    func resolveCMYKProfileIfNeeded(
        outputColorSpace: PrintColorSpace,
        printerConfig: PrinterConfiguration?,
        warnings: inout [PdfExportWarning]
    ) -> (url: URL?, colorSpace: CGColorSpace?) {
        guard outputColorSpace == .cmyk else { return (nil, nil) }
        if let overrideURL = renderOptions.cmykProfileURLOverride {
            if let validSpace = try? ColorSyncSoftProofing.validateICCProfile(at: overrideURL),
               validSpace.model == .cmyk {
                return (overrideURL, validSpace)
            }
            warnings.append(PdfExportWarning(
                code: .invalidIccProfileFallbackToGenericCmyk,
                message: "ICC profile '\(overrideURL.lastPathComponent)' is invalid CMYK; using Generic CMYK."
            ))
            return (nil, CGColorSpace(name: CGColorSpace.genericCMYK))
        }

        if let relPath = printerConfig?.iccProfileRelPath,
           let resolvedURL = safeResolveProfileURL(relPath: relPath) {
            if let validSpace = try? ColorSyncSoftProofing.validateICCProfile(at: resolvedURL),
               validSpace.model == .cmyk {
                return (resolvedURL, validSpace)
            }
            warnings.append(PdfExportWarning(
                code: .invalidIccProfileFallbackToGenericCmyk,
                message: "ICC profile '\(relPath)' is invalid CMYK; using Generic CMYK."
            ))
        }
        return (nil, CGColorSpace(name: CGColorSpace.genericCMYK))
    }

    func safeResolveProfileURL(relPath: String) -> URL? {
        let trimmed = relPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains(".."), !trimmed.hasPrefix("/") else { return nil }
        let searchRoots = [
            renderOptions.iccProfilesDirectory,
            StoragePaths.standard.profilesDir.appendingPathComponent("icc", isDirectory: true)
        ].compactMap { $0 }
        for root in searchRoots {
            let candidate = root.appendingPathComponent(trimmed).standardizedFileURL
            if candidate.path.hasPrefix(root.standardizedFileURL.path),
               FileManager.default.fileExists(atPath: candidate.path) {
                return candidate
            }
        }
        return nil
    }

    func resolveCalibration(
        printerConfig: PrinterConfiguration?,
        applyPrinterCalibration: Bool,
        warnings: inout [PdfExportWarning]
    ) -> (CalibrationShiftMm, [CalibrationWarning]) {
        guard applyPrinterCalibration, let printerConfig else {
            return (CalibrationShiftMm(dxMm: 0.0, dyMm: 0.0), [])
        }
        let evaluation = CalibrationTestSheetGenerator.evaluateCalibration(for: printerConfig)
        if evaluation.warnings.contains(.anisotropicFeedDrift) {
            warnings.append(PdfExportWarning(
                code: .anisotropicFeedDrift,
                message: "Asymmetric 4-edge feed drift detected; applying rigid 1:1 shift without scaling."
            ))
        }
        return evaluation
    }

    func openPdfContext(
        at outputPdfURL: URL,
        firstSheet: LayoutSheet,
        outputColorSpace: PrintColorSpace,
        cmykColorSpace: CGColorSpace?
    ) throws -> CGContext {
        var mediaBox = CGRect(
            x: 0.0,
            y: 0.0,
            width: UnitConverter.mmToPt(firstSheet.paperDimensionsMm.width),
            height: UnitConverter.mmToPt(firstSheet.paperDimensionsMm.height)
        )
        var auxInfo: [CFString: Any] = [
            kCGPDFContextCreator: "PrintCraft2DEngine" as CFString,
            kCGPDFContextTitle: "PrintCraft Studio Export" as CFString
        ]
        if outputColorSpace == .cmyk, let cmykSpace = cmykColorSpace {
            let intent: [CFString: Any] = [
                kCGPDFXOutputIntentSubtype: "GTS_PDFX" as CFString,
                kCGPDFXOutputConditionIdentifier: "CGATS TR 001" as CFString,
                kCGPDFXOutputCondition: "PrintCraft Studio CMYK Output" as CFString,
                kCGPDFXRegistryName: "http://www.color.org" as CFString,
                kCGPDFXInfo: "PrintCraft Studio 300 DPI CMYK" as CFString,
                kCGPDFXDestinationOutputProfile: cmykSpace
            ]
            auxInfo[kCGPDFContextOutputIntent] = intent as CFDictionary
        }
        guard let context = CGContext(outputPdfURL as CFURL, mediaBox: &mediaBox, auxInfo as CFDictionary) else {
            throw PdfExportError.pdfContextCreationFailed(outputPdfURL)
        }
        return context
    }

    func renderSheet(
        _ ctx: SheetRenderContext,
        into pdfContext: CGContext,
        state: inout ExportRunState,
        warnings: inout [PdfExportWarning]
    ) throws {
        let paperDims = ctx.sheet.paperDimensionsMm
        var pageBox = CGRect(
            x: 0.0, y: 0.0,
            width: UnitConverter.mmToPt(paperDims.width),
            height: UnitConverter.mmToPt(paperDims.height)
        )
        let boxData = Data(bytes: &pageBox, count: MemoryLayout<CGRect>.size) as CFData
        pdfContext.beginPDFPage([kCGPDFContextMediaBox: boxData, kCGPDFContextTrimBox: boxData] as CFDictionary)
        pdfContext.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0)
        pdfContext.fill(pageBox)

        pdfContext.saveGState()
        if ctx.appliedShiftMm.dxMm != 0.0 || ctx.appliedShiftMm.dyMm != 0.0 {
            pdfContext.translateBy(
                x: CGFloat(UnitConverter.mmToPt(ctx.appliedShiftMm.dxMm)),
                y: CGFloat(UnitConverter.mmToPt(ctx.appliedShiftMm.dyMm))
            )
        }

        let clampedBleeds = ctx.sheet.slots.indices.map { idx in
            PdfSheetOverlayRenderer.clampedBleedRectMm(forIndex: idx, in: ctx.sheet.slots, paperDims: paperDims)
        }
        try renderSheetSlots(ctx, clampedBleeds: clampedBleeds, into: pdfContext, state: &state, warnings: &warnings)
        PdfSheetOverlayRenderer.drawCutMarks(
            ctx.cutSegments, slots: ctx.sheet.slots, paperDims: paperDims, options: renderOptions, in: pdfContext
        )
        if renderOptions.showMarginCutLabels {
            PdfSheetOverlayRenderer.drawMarginCutLabelIfFits(
                sheet: ctx.sheet, totalSheets: ctx.totalSheets, clampedBleeds: clampedBleeds,
                options: renderOptions, in: pdfContext,
                overlappedSlot: &state.marginLabelOverlappedSlot, warnings: &warnings
            )
        }
        pdfContext.restoreGState()
        pdfContext.endPDFPage()
    }
}

private extension StreamingPdfExporter {
    func renderSheetSlots(
        _ ctx: SheetRenderContext,
        clampedBleeds: [RectMm],
        into pdfContext: CGContext,
        state: inout ExportRunState,
        warnings: inout [PdfExportWarning]
    ) throws {
        var missingItemWarned: Set<String> = []
        var pdfCache: (url: URL, document: PDFDocument)?
        for (slotIdx, slot) in ctx.sheet.slots.enumerated() {
            try autoreleasepool {
                try renderSlot(
                    slot: slot, bleedRectMm: clampedBleeds[slotIdx], sheetContext: ctx,
                    pdfCache: &pdfCache, into: pdfContext,
                    missingItemWarned: &missingItemWarned, warnings: &warnings
                )
            }
            state.renderedSlots += 1
        }
        pdfCache = nil
    }

    func renderSlot(
        slot: PlacedPhotoSlot,
        bleedRectMm: RectMm,
        sheetContext: SheetRenderContext,
        pdfCache: inout (url: URL, document: PDFDocument)?,
        into pdfContext: CGContext,
        missingItemWarned: inout Set<String>,
        warnings: inout [PdfExportWarning]
    ) throws {
        let paperH = sheetContext.sheet.paperDimensionsMm.height
        let outerRectPt = PdfSheetOverlayRenderer.pdfRect(from: bleedRectMm, paperHeightMm: paperH)
        let cornerPt = CGFloat(UnitConverter.mmToPt(slot.cornerRadiusMm))

        guard let sourceURL = sheetContext.resolvedSourceURLs[slot.orderItemId] else {
            drawPlaceholderSlot(
                slot: slot, outerRectPt: outerRectPt, cornerPt: cornerPt, paperH: paperH, in: pdfContext
            )
            recordMissingSourceWarning(
                slot: slot, sheetContext: sheetContext, missingItemWarned: &missingItemWarned, warnings: &warnings
            )
            return
        }

        guard FileManager.default.fileExists(atPath: sourceURL.path) else {
            throw PdfExportError.missingSourceAsset(itemId: slot.orderItemId, url: sourceURL)
        }

        let (targetRectPt, contentCornerPt) = prepareSlotTargetAndBorder(
            slot: slot, bleedRectMm: bleedRectMm, outerRectPt: outerRectPt,
            cornerPt: cornerPt, paperH: paperH, in: pdfContext
        )
        try PdfSlotContentRenderer.drawContent(
            item: sheetContext.itemsById[slot.orderItemId],
            sourceURL: sourceURL,
            isRotated90: slot.isRotated90,
            targetRectPt: targetRectPt,
            cornerPt: contentCornerPt,
            outputColorSpace: sheetContext.outputColorSpace,
            cmykProfileURL: sheetContext.cmykProfileURL,
            targetDpi: sheetContext.targetDpi,
            imagePipeline: imagePipeline,
            pdfCache: &pdfCache,
            in: pdfContext
        )
        let trimRectPt = PdfSheetOverlayRenderer.pdfRect(from: slot.frameMm, paperHeightMm: paperH)
        PdfSlotContentRenderer.drawSeasonalFrameOverlayIfPresent(
            frameStyleId: slot.frameStyleId,
            trimRectPt: trimRectPt,
            cornerPt: cornerPt,
            isRotated90: slot.isRotated90,
            in: pdfContext
        )
    }

    func recordMissingSourceWarning(
        slot: PlacedPhotoSlot,
        sheetContext: SheetRenderContext,
        missingItemWarned: inout Set<String>,
        warnings: inout [PdfExportWarning]
    ) {
        guard sheetContext.itemsById[slot.orderItemId] != nil,
              !missingItemWarned.contains(slot.orderItemId) else {
            return
        }
        missingItemWarned.insert(slot.orderItemId)
        warnings.append(PdfExportWarning(
            code: .missingSourceURL,
            sheetIndex: sheetContext.sheet.sheetIndex,
            itemId: slot.orderItemId,
            message: "Missing resolved source URL for item '\(slot.orderItemId)'."
        ))
    }

    func prepareSlotTargetAndBorder(
        slot: PlacedPhotoSlot,
        bleedRectMm: RectMm,
        outerRectPt: CGRect,
        cornerPt: CGFloat,
        paperH: Double,
        in pdfContext: CGContext
    ) -> (CGRect, CGFloat) {
        if slot.borderStyle == .none {
            return (outerRectPt, cornerPt)
        }
        PdfSheetOverlayRenderer.fillRoundedRect(
            outerRectPt, cornerRadius: cornerPt, color: (1.0, 1.0, 1.0, 1.0), in: pdfContext
        )
        let contentTargetMm = SpecializedTemplateSolver.insetContentRect(
            for: slot.frameMm, borderStyle: slot.borderStyle, isRotated90: slot.isRotated90
        )
        let minInsetMm = max(0.0, contentTargetMm.minX - slot.frameMm.minX)
        let contentCornerPt = CGFloat(UnitConverter.mmToPt(max(0.0, slot.cornerRadiusMm - minInsetMm)))
        return (PdfSheetOverlayRenderer.pdfRect(from: contentTargetMm, paperHeightMm: paperH), contentCornerPt)
    }

    func drawPlaceholderSlot(
        slot: PlacedPhotoSlot,
        outerRectPt: CGRect,
        cornerPt: CGFloat,
        paperH: Double,
        in pdfContext: CGContext
    ) {
        if slot.borderStyle != .none {
            PdfSheetOverlayRenderer.fillRoundedRect(
                outerRectPt, cornerRadius: cornerPt, color: (1.0, 1.0, 1.0, 1.0), in: pdfContext
            )
            let insetMm = SpecializedTemplateSolver.insetContentRect(
                for: slot.frameMm, borderStyle: slot.borderStyle, isRotated90: slot.isRotated90
            )
            let insetPt = PdfSheetOverlayRenderer.pdfRect(from: insetMm, paperHeightMm: paperH)
            PdfSheetOverlayRenderer.fillRoundedRect(
                insetPt, cornerRadius: 0.0, color: (0.97, 0.97, 0.97, 1.0), in: pdfContext
            )
        } else {
            PdfSheetOverlayRenderer.fillRoundedRect(
                outerRectPt, cornerRadius: cornerPt, color: (0.98, 0.98, 0.98, 1.0), in: pdfContext
            )
        }
    }
}
