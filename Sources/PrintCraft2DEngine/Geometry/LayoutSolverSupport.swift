import Foundation
import PrintCraftCore

/// Shared layout solver validation and metric finalization utilities.
enum LayoutSolverSupport {
    private static let fitEpsilonMm: Double = 1e-6
    private static let sizeMatchEpsilonMm: Double = 0.01

    struct ResolvedContext {
        let paperSizeMm: SizeMm
        let printableWidth: Double
        let printableHeight: Double
    }

    struct OrientationChoice {
        let width: Double
        let height: Double
        let isRotated90: Bool
        let columns: Int
        let rows: Int

        var capacity: Int { columns * rows }
    }

    struct SlotOccurrence {
        let item: OrderPhotoItem
        let originOrderId: String?
    }

    static func validateContext(config: LayoutSheetConfiguration) throws -> ResolvedContext {
        let paperSizeMm = try PaperRegistry.resolveDimensions(
            for: config.paperSize,
            customDimensionsMm: config.customPaperDimensionsMm
        )
        let margins = config.marginMm
        guard margins.top.isFinite, margins.left.isFinite,
              margins.bottom.isFinite, margins.right.isFinite,
              margins.top >= 0.0, margins.left >= 0.0,
              margins.bottom >= 0.0, margins.right >= 0.0 else {
            throw LayoutError.invalidConfiguration(reason: "Margins must be finite and non-negative.")
        }
        guard config.gapBetweenPhotosMm.isFinite, config.gapBetweenPhotosMm >= 0.0,
              config.bleedMarginMm.isFinite, config.bleedMarginMm >= 0.0 else {
            throw LayoutError.invalidConfiguration(reason: "Gap and bleed must be finite and non-negative.")
        }

        let printableWidth = paperSizeMm.width - margins.horizontalTotal
        let printableHeight = paperSizeMm.height - margins.verticalTotal
        guard printableWidth > fitEpsilonMm, printableHeight > fitEpsilonMm else {
            throw LayoutError.invalidConfiguration(
                reason: "Printable area is non-positive after subtracting margins."
            )
        }
        return ResolvedContext(
            paperSizeMm: paperSizeMm,
            printableWidth: printableWidth,
            printableHeight: printableHeight
        )
    }

    static func stableSortBySlotOrder(_ items: [OrderPhotoItem]) -> [OrderPhotoItem] {
        items.enumerated()
            .sorted { lhs, rhs in
                lhs.element.slotOrder != rhs.element.slotOrder
                    ? lhs.element.slotOrder < rhs.element.slotOrder
                    : lhs.offset < rhs.offset
            }
            .map(\.element)
    }

    static func fitCount(available: Double, itemDimension: Double, gap: Double) -> Int {
        guard itemDimension > 0.0, itemDimension <= available + fitEpsilonMm else { return 0 }
        let pitch = itemDimension + gap
        guard pitch > 0.0 else { return 0 }
        return 1 + Int(floor((available - itemDimension + fitEpsilonMm) / pitch))
    }

    static func bestGridOrientation(
        for item: OrderPhotoItem,
        context: ResolvedContext,
        config: LayoutSheetConfiguration
    ) throws -> OrientationChoice {
        let unrotated = OrientationChoice(
            width: item.photoWidthMm,
            height: item.photoHeightMm,
            isRotated90: false,
            columns: fitCount(
                available: context.printableWidth, itemDimension: item.photoWidthMm, gap: config.gapBetweenPhotosMm
            ),
            rows: fitCount(
                available: context.printableHeight, itemDimension: item.photoHeightMm, gap: config.gapBetweenPhotosMm
            )
        )
        if config.allowRotation {
            let rotated = OrientationChoice(
                width: item.photoHeightMm,
                height: item.photoWidthMm,
                isRotated90: true,
                columns: fitCount(
                    available: context.printableWidth, itemDimension: item.photoHeightMm, gap: config.gapBetweenPhotosMm
                ),
                rows: fitCount(
                    available: context.printableHeight, itemDimension: item.photoWidthMm, gap: config.gapBetweenPhotosMm
                )
            )
            if rotated.capacity > unrotated.capacity && rotated.capacity > 0 { return rotated }
        }
        guard unrotated.capacity > 0 else {
            throw LayoutError.itemExceedsPrintableArea(itemId: item.id)
        }
        return unrotated
    }

    static func fitSingleOrientation(
        for item: OrderPhotoItem,
        context: ResolvedContext,
        allowRotation: Bool
    ) throws -> (width: Double, height: Double, isRotated90: Bool) {
        if item.photoWidthMm <= context.printableWidth + fitEpsilonMm &&
            item.photoHeightMm <= context.printableHeight + fitEpsilonMm {
            return (item.photoWidthMm, item.photoHeightMm, false)
        }
        if allowRotation &&
            item.photoHeightMm <= context.printableWidth + fitEpsilonMm &&
            item.photoWidthMm <= context.printableHeight + fitEpsilonMm {
            return (item.photoHeightMm, item.photoWidthMm, true)
        }
        throw LayoutError.itemExceedsPrintableArea(itemId: item.id)
    }

    static func allItemsMatchGridSize(_ items: [OrderPhotoItem]) -> Bool {
        guard let first = items.first else { return true }
        return items.allSatisfy {
            abs($0.photoWidthMm - first.photoWidthMm) <= sizeMatchEpsilonMm &&
            abs($0.photoHeightMm - first.photoHeightMm) <= sizeMatchEpsilonMm
        }
    }

    static func makeSlot(
        sheetIndex: Int,
        slotIndex: Int,
        item: OrderPhotoItem,
        originOrderId: String?,
        frameMm: RectMm,
        isRotated90: Bool,
        bleedInsets: EdgeInsetsMm
    ) -> PlacedPhotoSlot {
        PlacedPhotoSlot(
            id: "slot_\(sheetIndex)_\(slotIndex)_\(item.id)",
            sheetIndex: sheetIndex,
            orderItemId: item.id,
            originOrderId: originOrderId,
            frameMm: frameMm,
            bleedFrameMm: frameMm.expanded(
                top: bleedInsets.top, left: bleedInsets.left,
                bottom: bleedInsets.bottom, right: bleedInsets.right
            ),
            isRotated90: isRotated90,
            borderStyle: item.borderStyle,
            cornerRadiusMm: item.cornerRadiusMm,
            frameStyleId: item.frameStyleId,
            isPolaroidMini: item.isPolaroidMini,
            isGiftSuggestion: item.isGiftBonusSlot
        )
    }

    static func buildResult(
        rawSheets: [(slots: [PlacedPhotoSlot], paperSize: SizeMm)],
        config: LayoutSheetConfiguration,
        giftCandidates: [EmptySlotSuggestion],
        extraWarnings: [LayoutWarning] = []
    ) -> LayoutResult {
        var sheets: [LayoutSheet] = []
        var cutMarksPerSheet: [[CutMarkSegmentMm]] = []
        sheets.reserveCapacity(rawSheets.count)
        cutMarksPerSheet.reserveCapacity(rawSheets.count)

        var totalPlaced = 0
        var totalUsedArea = 0.0
        var totalPaperArea = 0.0

        for (sheetIndex, raw) in rawSheets.enumerated() {
            let cutOutput = CutMarksGenerator.generate(
                slots: raw.slots, paperDimensionsMm: raw.paperSize, config: config
            )
            sheets.append(LayoutSheet(
                id: "sheet_\(sheetIndex)", sheetIndex: sheetIndex,
                paperDimensionsMm: raw.paperSize, slots: raw.slots,
                straightCutLineCount: cutOutput.straightCutLineCount
            ))
            cutMarksPerSheet.append(cutOutput.segments)
            totalPlaced += raw.slots.count
            totalPaperArea += raw.paperSize.areaMm2
            totalUsedArea += raw.slots.reduce(0.0) { $0 + $1.frameMm.areaMm2 }
        }

        let utilization = totalPaperArea > 0.0
            ? min(100.0, max(0.0, (totalUsedArea / totalPaperArea) * 100.0))
            : 0.0
        let warnings = collectWarnings(
            sheets: sheets, config: config, extraWarnings: extraWarnings
        )

        return LayoutResult(
            sheets: sheets,
            totalPlacedPhotos: totalPlaced,
            totalSheetCount: sheets.count,
            paperUtilizationPercent: utilization,
            paperWastePercent: max(0.0, 100.0 - utilization),
            cutMarksPerSheet: cutMarksPerSheet,
            emptySlotGiftCandidates: Array(giftCandidates.prefix(2)),
            warnings: warnings
        )
    }

    private static func collectWarnings(
        sheets: [LayoutSheet],
        config: LayoutSheetConfiguration,
        extraWarnings: [LayoutWarning]
    ) -> [LayoutWarning] {
        var warnings = extraWarnings
        let touchesPaperEdge = sheets.contains { sheet in
            sheet.slots.contains { slot in
                let frame = slot.frameMm
                return frame.minX <= 0.01 || frame.minY <= 0.01 ||
                    frame.maxX >= sheet.paperDimensionsMm.width - 0.01 ||
                    frame.maxY >= sheet.paperDimensionsMm.height - 0.01
            }
        }
        if touchesPaperEdge {
            warnings.append(LayoutWarning(
                code: .borderlessPrinterRequired,
                message: "Layout reaches paper edges; enable borderless printing on printer driver."
            ))
        }
        if !sheets.isEmpty, config.showMarginCutLabels,
           config.marginMm.top < 4.0 && config.marginMm.bottom < 4.0 {
            warnings.append(LayoutWarning(
                code: .marginTooNarrowForCutLabels,
                message: "Top/bottom margins are under 4.0 mm; margin cut labels may be omitted."
            ))
        }
        return warnings
    }

    static func emptyResult() -> LayoutResult {
        LayoutResult(
            sheets: [], totalPlacedPhotos: 0, totalSheetCount: 0,
            paperUtilizationPercent: 0.0, paperWastePercent: 100.0,
            cutMarksPerSheet: [], emptySlotGiftCandidates: [], warnings: []
        )
    }
}
