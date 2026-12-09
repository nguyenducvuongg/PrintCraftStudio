import Foundation
import PrintCraftCore

/// Specialized retail layout presets (ID 3x4, Polaroid Mini/6x9, Photobooth 4-strip)
/// plus residual empty-slot gift detection and aspect-preserving frame scaling.
public enum SpecializedTemplateSolver: Sendable {
    public static func solveID3x4(
        items: [OrderPhotoItem],
        paperSize: PaperSize = .a4,
        borderlessMax49: Bool = true,
        cutLineStyle: CutLineStyle = .sharedCutLines
    ) throws -> LayoutResult {
        guard !items.isEmpty else { return LayoutSolverSupport.emptyResult() }
        let sorted = LayoutSolverSupport.stableSortBySlotOrder(items)

        switch paperSize {
        case .a4 where borderlessMax49:
            return try SpecializedPresetHelper.solveFixedGridPreset(
                items: sorted,
                spec: SpecializedPresetHelper.GridPresetSpec(
                    paperSize: .a4, slotSizeMm: SizeMm(width: 30.0, height: 40.0), isRotated90: false,
                    columns: 7, rows: 7, marginMm: EdgeInsetsMm(top: 5.5, left: 0.0, bottom: 5.5, right: 0.0),
                    gapX: 0.0, gapY: 1.0, bleedMarginMm: 0.0, cutLineStyle: cutLineStyle,
                    overrideBorderStyle: nil, overridePolaroidMini: nil
                )
            )
        case .a4:
            return try SpecializedPresetHelper.solveFixedGridPreset(
                items: sorted,
                spec: SpecializedPresetHelper.GridPresetSpec(
                    paperSize: .a4, slotSizeMm: SizeMm(width: 30.0, height: 40.0), isRotated90: false,
                    columns: 6, rows: 6, marginMm: EdgeInsetsMm(all: 10.0),
                    gapX: 2.0, gapY: 2.0, bleedMarginMm: 1.0, cutLineStyle: cutLineStyle,
                    overrideBorderStyle: nil, overridePolaroidMini: nil
                )
            )
        case .p10x15:
            return try SpecializedPresetHelper.solveFixedGridPreset(
                items: sorted,
                spec: SpecializedPresetHelper.GridPresetSpec(
                    paperSize: .p10x15, slotSizeMm: SizeMm(width: 40.0, height: 30.0), isRotated90: true,
                    columns: 2, rows: 5, marginMm: EdgeInsetsMm(top: 0.0, left: 8.0, bottom: 0.0, right: 8.0),
                    gapX: 4.0, gapY: 0.0, bleedMarginMm: 0.0, cutLineStyle: cutLineStyle,
                    overrideBorderStyle: nil, overridePolaroidMini: nil
                )
            )
        case .a5, .custom:
            let normalized = SpecializedPresetHelper.normalizeItems(sorted, widthMm: 30.0, heightMm: 40.0)
            let cfg = LayoutSheetConfiguration(
                paperSize: paperSize, layoutMode: .repeat,
                marginMm: EdgeInsetsMm(all: borderlessMax49 ? 0.0 : 5.0),
                gapBetweenPhotosMm: borderlessMax49 ? 0.0 : 2.0,
                bleedMarginMm: borderlessMax49 ? 0.0 : 1.0,
                hasCutLines: true, cutLineStyle: cutLineStyle, allowRotation: true
            )
            return try GridSolver().solve(items: normalized, config: cfg)
        }
    }

    public static func solvePolaroidMini(
        items: [OrderPhotoItem],
        borderStyle: BorderStyle = .thickBase,
        paperSize: PaperSize = .a4
    ) throws -> LayoutResult {
        guard !items.isEmpty else { return LayoutSolverSupport.emptyResult() }
        let sorted = LayoutSolverSupport.stableSortBySlotOrder(items)

        if paperSize == .a4 {
            return try SpecializedPresetHelper.solveFixedGridPreset(
                items: sorted,
                spec: SpecializedPresetHelper.GridPresetSpec(
                    paperSize: .a4, slotSizeMm: SizeMm(width: 86.0, height: 54.0), isRotated90: true,
                    columns: 2, rows: 5, marginMm: EdgeInsetsMm(top: 7.5, left: 14.0, bottom: 7.5, right: 14.0),
                    gapX: 10.0, gapY: 3.0, bleedMarginMm: 1.5, cutLineStyle: .fullThroughLines,
                    overrideBorderStyle: borderStyle, overridePolaroidMini: true
                )
            )
        }
        let normalized = SpecializedPresetHelper.normalizeItems(
            sorted, widthMm: 54.0, heightMm: 86.0, borderStyle: borderStyle, isPolaroidMini: true
        )
        let cfg = LayoutSheetConfiguration(
            paperSize: paperSize, layoutMode: .grid, marginMm: EdgeInsetsMm(all: 5.0),
            gapBetweenPhotosMm: 3.0, bleedMarginMm: 1.5, cutLineStyle: .fullThroughLines, allowRotation: true
        )
        return try GridSolver().solve(items: normalized, config: cfg)
    }

    public static func solvePolaroid6x9(
        items: [OrderPhotoItem],
        borderStyle: BorderStyle = .thickBase,
        paperSize: PaperSize = .a4
    ) throws -> LayoutResult {
        guard !items.isEmpty else { return LayoutSolverSupport.emptyResult() }
        let normalized = SpecializedPresetHelper.normalizeItems(
            LayoutSolverSupport.stableSortBySlotOrder(items),
            widthMm: 60.0, heightMm: 90.0, borderStyle: borderStyle, isPolaroidMini: false
        )
        let cfg = LayoutSheetConfiguration(
            paperSize: paperSize, layoutMode: .grid, marginMm: EdgeInsetsMm(all: 5.0),
            gapBetweenPhotosMm: 3.0, bleedMarginMm: 1.5, cutLineStyle: .marginTicks, allowRotation: true
        )
        return try GridSolver().solve(items: normalized, config: cfg)
    }

    public static func insetContentRect(
        for frameMm: RectMm,
        borderStyle: BorderStyle,
        isRotated90: Bool = false
    ) -> RectMm {
        switch borderStyle {
        case .none:
            return frameMm
        case .thin:
            return frameMm.inset(by: EdgeInsetsMm(all: 3.0))
        case .thickBase:
            let insets = isRotated90
                ? EdgeInsetsMm(top: 4.0, left: 4.0, bottom: 4.0, right: 14.0)
                : EdgeInsetsMm(top: 4.0, left: 4.0, bottom: 14.0, right: 4.0)
            return frameMm.inset(by: insets)
        }
    }

    public static func solvePhotoboothStrip(
        items: [OrderPhotoItem],
        paperSize: PaperSize = .a4,
        cutLineStyle: CutLineStyle = .marginTicks
    ) throws -> LayoutResult {
        guard !items.isEmpty else { return LayoutSolverSupport.emptyResult() }
        let sorted = LayoutSolverSupport.stableSortBySlotOrder(items)
        var occurrences = SpecializedPresetHelper.expandOccurrences(items: sorted)
        if sorted.count == 1 && occurrences.count == 1 {
            occurrences = Array(repeating: occurrences[0], count: 4)
        }

        let geometry = try SpecializedPresetHelper.photoboothGeometry(for: paperSize, fallbackItemId: sorted[0].id)
        let framesPerSheet = 4 * geometry.stripsPerRow * geometry.stripRowsPerSheet
        let rawSheets = SpecializedPresetHelper.buildRawSheets(
            occurrences: occurrences, perSheet: framesPerSheet, paperDims: geometry.paperDimensions
        ) { sheetIdx, localIdx, occ in
            SpecializedPresetHelper.makePhotoboothSlot(
                sheetIdx: sheetIdx, localIdx: localIdx, occurrence: occ, geometry: geometry
            )
        }

        let cfg = LayoutSheetConfiguration(
            paperSize: paperSize, layoutMode: .collage, marginMm: geometry.marginMm,
            gapBetweenPhotosMm: geometry.frameGapY, bleedMarginMm: 1.5,
            hasCutLines: true, cutLineStyle: cutLineStyle, allowRotation: false
        )
        return LayoutSolverSupport.buildResult(rawSheets: rawSheets, config: cfg, giftCandidates: [])
    }

    public static func detectEmptySlotGiftCandidates(
        in result: LayoutResult,
        for item: OrderPhotoItem,
        config: LayoutSheetConfiguration,
        maxSuggestions: Int = 2
    ) -> [EmptySlotSuggestion] {
        SpecializedPresetHelper.detectEmptySlotGiftCandidates(
            in: result,
            candidateSizeMm: SizeMm(width: item.photoWidthMm, height: item.photoHeightMm),
            marginMm: config.marginMm,
            gapMm: config.gapBetweenPhotosMm,
            maxSuggestions: maxSuggestions,
            allowRotation: config.allowRotation
        )
    }

    public static func detectEmptySlotGiftCandidates(
        in result: LayoutResult,
        candidateSizeMm: SizeMm,
        marginMm: EdgeInsetsMm,
        gapMm: Double,
        maxSuggestions: Int = 2
    ) -> [EmptySlotSuggestion] {
        SpecializedPresetHelper.detectEmptySlotGiftCandidates(
            in: result, candidateSizeMm: candidateSizeMm, marginMm: marginMm,
            gapMm: gapMm, maxSuggestions: maxSuggestions, allowRotation: true
        )
    }

    public static func computeAspectPreservingFrameRect(
        frameDesignAspectRatio: Double,
        targetPhotoRectMm: RectMm
    ) -> RectMm {
        guard frameDesignAspectRatio.isFinite, frameDesignAspectRatio > 0.0,
              targetPhotoRectMm.width.isFinite, targetPhotoRectMm.height.isFinite,
              targetPhotoRectMm.width > 0.0, targetPhotoRectMm.height > 0.0 else {
            return targetPhotoRectMm
        }
        let targetAspect = targetPhotoRectMm.width / targetPhotoRectMm.height
        let fittedWidth = frameDesignAspectRatio >= targetAspect
            ? targetPhotoRectMm.width : targetPhotoRectMm.height * frameDesignAspectRatio
        let fittedHeight = frameDesignAspectRatio >= targetAspect
            ? fittedWidth / frameDesignAspectRatio : targetPhotoRectMm.height
        return RectMm(
            xMm: targetPhotoRectMm.minX + (targetPhotoRectMm.width - fittedWidth) * 0.5,
            yMm: targetPhotoRectMm.minY + (targetPhotoRectMm.height - fittedHeight) * 0.5,
            width: fittedWidth,
            height: fittedHeight
        )
    }
}

private enum SpecializedPresetHelper {
    struct GridPresetSpec {
        let paperSize: PaperSize
        let slotSizeMm: SizeMm
        let isRotated90: Bool
        let columns: Int
        let rows: Int
        let marginMm: EdgeInsetsMm
        let gapX: Double
        let gapY: Double
        let bleedMarginMm: Double
        let cutLineStyle: CutLineStyle
        let overrideBorderStyle: BorderStyle?
        let overridePolaroidMini: Bool?
    }

    struct PhotoboothGeometry {
        let paperDimensions: SizeMm
        let frameSize: SizeMm
        let marginMm: EdgeInsetsMm
        let stripGapX: Double
        let stripGapY: Double
        let frameGapY: Double
        let stripsPerRow: Int
        let stripRowsPerSheet: Int
    }

    static func detectEmptySlotGiftCandidates(
        in result: LayoutResult,
        candidateSizeMm: SizeMm,
        marginMm: EdgeInsetsMm,
        gapMm: Double,
        maxSuggestions: Int,
        allowRotation: Bool
    ) -> [EmptySlotSuggestion] {
        guard let lastSheet = result.sheets.last, maxSuggestions > 0,
              candidateSizeMm.width.isFinite, candidateSizeMm.height.isFinite,
              candidateSizeMm.width > 0.0, candidateSizeMm.height > 0.0,
              gapMm.isFinite, gapMm >= 0.0 else { return [] }

        let printableW = lastSheet.paperDimensionsMm.width - marginMm.horizontalTotal
        let printableH = lastSheet.paperDimensionsMm.height - marginMm.verticalTotal
        guard printableW > FreeRectBin.fitEpsilon, printableH > FreeRectBin.fitEpsilon else { return [] }

        var bin = FreeRectBin(size: SizeMm(width: printableW + gapMm, height: printableH + gapMm))
        for slot in lastSheet.slots {
            bin.subtract(placed: BinRect(
                xMm: slot.frameMm.minX - marginMm.left, yMm: slot.frameMm.minY - marginMm.top,
                width: slot.frameMm.width + gapMm, height: slot.frameMm.height + gapMm
            ))
        }

        let limit = min(2, maxSuggestions)
        var suggestions: [EmptySlotSuggestion] = []
        for idx in 0..<limit {
            guard let cand = bin.bestPlacement(
                trimWidth: candidateSizeMm.width, trimHeight: candidateSizeMm.height,
                gap: gapMm, allowRotation: allowRotation, metric: .bestShortSideFit
            ) else { break }
            bin.subtract(placed: cand.rect)
            let frame = RectMm(
                xMm: marginMm.left + cand.rect.minX, yMm: marginMm.top + cand.rect.minY,
                width: cand.trimWidth, height: cand.trimHeight
            )
            suggestions.append(EmptySlotSuggestion(
                id: "gift_\(lastSheet.sheetIndex)_\(idx)", sheetIndex: lastSheet.sheetIndex,
                candidateFrameMm: frame, suggestedTemplateId: "tpl_xmas_snow_ice",
                message: "Empty slot available for complimentary seasonal frame gift."
            ))
        }
        return suggestions
    }

    static func normalizeItems(
        _ items: [OrderPhotoItem],
        widthMm: Double,
        heightMm: Double,
        borderStyle: BorderStyle? = nil,
        isPolaroidMini: Bool? = nil
    ) -> [OrderPhotoItem] {
        items.map { item -> OrderPhotoItem in
            var copy = item
            copy.photoWidthMm = widthMm
            copy.photoHeightMm = heightMm
            if let borderStyle { copy.borderStyle = borderStyle }
            if let isPolaroidMini { copy.isPolaroidMini = isPolaroidMini }
            return copy
        }
    }

    static func expandOccurrences(items: [OrderPhotoItem]) -> [LayoutSolverSupport.SlotOccurrence] {
        items.flatMap { item in
            Array(
                repeating: LayoutSolverSupport.SlotOccurrence(item: item, originOrderId: item.sourceOriginOrderId),
                count: max(1, item.quantity)
            )
        }
    }

    static func buildRawSheets(
        occurrences: [LayoutSolverSupport.SlotOccurrence],
        perSheet: Int,
        paperDims: SizeMm,
        makeSlot: (Int, Int, LayoutSolverSupport.SlotOccurrence) -> PlacedPhotoSlot
    ) -> [(slots: [PlacedPhotoSlot], paperSize: SizeMm)] {
        let sheetCount = (occurrences.count + perSheet - 1) / perSheet
        var rawSheets: [(slots: [PlacedPhotoSlot], paperSize: SizeMm)] = []
        rawSheets.reserveCapacity(sheetCount)
        for sheetIdx in 0..<sheetCount {
            let start = sheetIdx * perSheet
            let end = min(occurrences.count, start + perSheet)
            let slots = (start..<end).map { offset in
                makeSlot(sheetIdx, offset - start, occurrences[offset])
            }
            rawSheets.append((slots, paperDims))
        }
        return rawSheets
    }

    static func solveFixedGridPreset(items: [OrderPhotoItem], spec: GridPresetSpec) throws -> LayoutResult {
        let paperDims = try PaperRegistry.resolveDimensions(for: spec.paperSize)
        let occurrences = expandOccurrences(items: items)
        let rawSheets = buildRawSheets(
            occurrences: occurrences, perSheet: spec.columns * spec.rows, paperDims: paperDims
        ) { sheetIdx, localIdx, occ in
            makePresetSlot(sheetIdx: sheetIdx, localIdx: localIdx, occ: occ, spec: spec, paperDims: paperDims)
        }
        let cfg = LayoutSheetConfiguration(
            paperSize: spec.paperSize, layoutMode: .grid, marginMm: spec.marginMm,
            gapBetweenPhotosMm: min(spec.gapX, spec.gapY), bleedMarginMm: spec.bleedMarginMm,
            hasCutLines: true, cutLineStyle: spec.cutLineStyle, allowRotation: spec.isRotated90
        )
        return LayoutSolverSupport.buildResult(rawSheets: rawSheets, config: cfg, giftCandidates: [])
    }

    private static func makePresetSlot(
        sheetIdx: Int,
        localIdx: Int,
        occ: LayoutSolverSupport.SlotOccurrence,
        spec: GridPresetSpec,
        paperDims: SizeMm
    ) -> PlacedPhotoSlot {
        let col = localIdx % spec.columns
        let row = localIdx / spec.columns
        let frame = RectMm(
            xMm: spec.marginMm.left + Double(col) * (spec.slotSizeMm.width + spec.gapX),
            yMm: spec.marginMm.top + Double(row) * (spec.slotSizeMm.height + spec.gapY),
            width: spec.slotSizeMm.width, height: spec.slotSizeMm.height
        )
        let bleed = clampedBleed(
            frame: frame, maxBleed: occ.item.enableBleed ? spec.bleedMarginMm : 0.0, paperDims: paperDims,
            limits: EdgeInsetsMm(
                top: row == 0 ? spec.marginMm.top : spec.gapY * 0.5,
                left: col == 0 ? spec.marginMm.left : spec.gapX * 0.5,
                bottom: row == spec.rows - 1 ? spec.marginMm.bottom : spec.gapY * 0.5,
                right: col == spec.columns - 1 ? spec.marginMm.right : spec.gapX * 0.5
            )
        )
        return PlacedPhotoSlot(
            id: "slot_\(sheetIdx)_\(localIdx)_\(occ.item.id)", sheetIndex: sheetIdx,
            orderItemId: occ.item.id, originOrderId: occ.originOrderId,
            frameMm: frame,
            bleedFrameMm: frame.expanded(top: bleed.top, left: bleed.left, bottom: bleed.bottom, right: bleed.right),
            isRotated90: spec.isRotated90,
            borderStyle: spec.overrideBorderStyle ?? occ.item.borderStyle,
            cornerRadiusMm: occ.item.cornerRadiusMm,
            frameStyleId: occ.item.frameStyleId,
            isPolaroidMini: spec.overridePolaroidMini ?? occ.item.isPolaroidMini,
            isGiftSuggestion: occ.item.isGiftBonusSlot
        )
    }

    private static func clampedBleed(
        frame: RectMm,
        maxBleed: Double,
        paperDims: SizeMm,
        limits: EdgeInsetsMm
    ) -> EdgeInsetsMm {
        EdgeInsetsMm(
            top: min(maxBleed, min(frame.minY, limits.top)),
            left: min(maxBleed, min(frame.minX, limits.left)),
            bottom: min(maxBleed, min(max(0.0, paperDims.height - frame.maxY), limits.bottom)),
            right: min(maxBleed, min(max(0.0, paperDims.width - frame.maxX), limits.right))
        )
    }

    static func photoboothGeometry(
        for paperSize: PaperSize,
        fallbackItemId: String
    ) throws -> PhotoboothGeometry {
        switch paperSize {
        case .p10x15:
            return PhotoboothGeometry(
                paperDimensions: SizeMm(width: 100.0, height: 150.0),
                frameSize: SizeMm(width: 42.0, height: 31.5),
                marginMm: EdgeInsetsMm(top: 6.0, left: 4.0, bottom: 6.0, right: 4.0),
                stripGapX: 8.0, stripGapY: 0.0, frameGapY: 4.0, stripsPerRow: 2, stripRowsPerSheet: 1
            )
        case .a4:
            return PhotoboothGeometry(
                paperDimensions: SizeMm(width: 210.0, height: 297.0),
                frameSize: SizeMm(width: 44.0, height: 31.5),
                marginMm: EdgeInsetsMm(top: 6.0, left: 8.0, bottom: 6.0, right: 8.0),
                stripGapX: 6.0, stripGapY: 15.0, frameGapY: 3.0, stripsPerRow: 4, stripRowsPerSheet: 2
            )
        case .a5, .custom:
            let dims = try PaperRegistry.resolveDimensions(for: paperSize)
            let margin = EdgeInsetsMm(all: 5.0)
            let frameSize = SizeMm(width: 42.0, height: 31.5)
            let stripHeight = 4.0 * frameSize.height + 9.0
            let cols = LayoutSolverSupport.fitCount(
                available: dims.width - margin.horizontalTotal, itemDimension: frameSize.width, gap: 6.0
            )
            let rows = LayoutSolverSupport.fitCount(
                available: dims.height - margin.verticalTotal, itemDimension: stripHeight, gap: 10.0
            )
            guard cols > 0, rows > 0 else { throw LayoutError.itemExceedsPrintableArea(itemId: fallbackItemId) }
            return PhotoboothGeometry(
                paperDimensions: dims, frameSize: frameSize, marginMm: margin,
                stripGapX: 6.0, stripGapY: 10.0, frameGapY: 3.0, stripsPerRow: cols, stripRowsPerSheet: rows
            )
        }
    }

    static func makePhotoboothSlot(
        sheetIdx: Int,
        localIdx: Int,
        occurrence: LayoutSolverSupport.SlotOccurrence,
        geometry: PhotoboothGeometry
    ) -> PlacedPhotoSlot {
        let stripIdx = localIdx / 4
        let frameInStrip = localIdx % 4
        let stripCol = stripIdx % geometry.stripsPerRow
        let stripRow = stripIdx / geometry.stripsPerRow
        let stripHeight = 4.0 * geometry.frameSize.height + 3.0 * geometry.frameGapY

        let originX = geometry.marginMm.left + Double(stripCol) * (geometry.frameSize.width + geometry.stripGapX)
        let originY = geometry.marginMm.top + Double(stripRow) * (stripHeight + geometry.stripGapY)
            + Double(frameInStrip) * (geometry.frameSize.height + geometry.frameGapY)
        let frame = RectMm(
            xMm: originX, yMm: originY, width: geometry.frameSize.width, height: geometry.frameSize.height
        )

        let item = occurrence.item
        let bleed = clampedBleed(
            frame: frame, maxBleed: item.enableBleed ? 1.5 : 0.0, paperDims: geometry.paperDimensions,
            limits: EdgeInsetsMm(
                top: frameInStrip == 0
                    ? (stripRow == 0 ? geometry.marginMm.top : geometry.stripGapY * 0.5) : geometry.frameGapY * 0.5,
                left: stripCol == 0 ? geometry.marginMm.left : geometry.stripGapX * 0.5,
                bottom: frameInStrip == 3
                    ? (stripRow == geometry.stripRowsPerSheet - 1 ? geometry.marginMm.bottom : geometry.stripGapY * 0.5)
                    : geometry.frameGapY * 0.5,
                right: stripCol == geometry.stripsPerRow - 1 ? geometry.marginMm.right : geometry.stripGapX * 0.5
            )
        )
        return PlacedPhotoSlot(
            id: "slot_\(sheetIdx)_\(localIdx)_\(item.id)", sheetIndex: sheetIdx,
            orderItemId: item.id, originOrderId: occurrence.originOrderId, frameMm: frame,
            bleedFrameMm: frame.expanded(top: bleed.top, left: bleed.left, bottom: bleed.bottom, right: bleed.right),
            isRotated90: false, borderStyle: item.borderStyle == .none ? .thickBase : item.borderStyle,
            cornerRadiusMm: item.cornerRadiusMm > 0.0 ? item.cornerRadiusMm : 2.0,
            frameStyleId: item.frameStyleId ?? "tpl_spec_photobooth_4strip",
            isPolaroidMini: false, isGiftSuggestion: item.isGiftBonusSlot
        )
    }
}
