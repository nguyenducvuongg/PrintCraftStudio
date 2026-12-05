import Foundation
import PrintCraftCore

/// Uniform row/column grid layout solver supporting 1,000+ photo batches cleanly.
public struct GridSolver: LayoutSolverProtocol {
    public init() {}

    public func solve(items: [OrderPhotoItem], config: LayoutSheetConfiguration) throws -> LayoutResult {
        try solve(items: items, config: config, preserveOriginFallback: false)
    }

    func solve(
        items: [OrderPhotoItem],
        config: LayoutSheetConfiguration,
        preserveOriginFallback: Bool,
        extraWarnings: [LayoutWarning] = []
    ) throws -> LayoutResult {
        guard !items.isEmpty else { return LayoutSolverSupport.emptyResult() }
        let context = try LayoutSolverSupport.validateContext(config: config)
        let sorted = LayoutSolverSupport.stableSortBySlotOrder(items)

        let occurrences = sorted.flatMap { item -> [LayoutSolverSupport.SlotOccurrence] in
            let origin = preserveOriginFallback
                ? (item.sourceOriginOrderId ?? (item.orderId.isEmpty ? nil : item.orderId))
                : item.sourceOriginOrderId
            return Array(
                repeating: LayoutSolverSupport.SlotOccurrence(item: item, originOrderId: origin),
                count: max(1, item.quantity)
            )
        }

        if LayoutSolverSupport.allItemsMatchGridSize(sorted) {
            return try solveUniformGrid(
                occurrences: occurrences, firstItem: sorted[0],
                context: context, config: config, extraWarnings: extraWarnings
            )
        }
        return try solveShelfGrid(
            occurrences: occurrences, context: context, config: config, extraWarnings: extraWarnings
        )
    }

    func solveUniformCount(
        item: OrderPhotoItem,
        count: Int,
        config: LayoutSheetConfiguration,
        extraWarnings: [LayoutWarning] = []
    ) throws -> LayoutResult {
        let context = try LayoutSolverSupport.validateContext(config: config)
        let occ = LayoutSolverSupport.SlotOccurrence(item: item, originOrderId: item.sourceOriginOrderId)
        return try solveUniformGrid(
            occurrences: Array(repeating: occ, count: max(1, count)),
            firstItem: item, context: context, config: config, extraWarnings: extraWarnings
        )
    }

    private func solveUniformGrid(
        occurrences: [LayoutSolverSupport.SlotOccurrence],
        firstItem: OrderPhotoItem,
        context: LayoutSolverSupport.ResolvedContext,
        config: LayoutSheetConfiguration,
        extraWarnings: [LayoutWarning]
    ) throws -> LayoutResult {
        let choice = try LayoutSolverSupport.bestGridOrientation(
            for: firstItem, context: context, config: config
        )
        let perSheet = choice.capacity
        let sheetCount = (occurrences.count + perSheet - 1) / perSheet

        var rawSheets: [(slots: [PlacedPhotoSlot], paperSize: SizeMm)] = []
        rawSheets.reserveCapacity(sheetCount)

        for sheetIdx in 0..<sheetCount {
            let startIdx = sheetIdx * perSheet
            let endIdx = min(occurrences.count, startIdx + perSheet)
            var slots: [PlacedPhotoSlot] = []
            slots.reserveCapacity(endIdx - startIdx)

            for offset in startIdx..<endIdx {
                slots.append(makeGridSlot(
                    sheetIdx: sheetIdx, localIdx: offset - startIdx,
                    occurrence: occurrences[offset], choice: choice, context: context, config: config
                ))
            }
            rawSheets.append((slots, context.paperSizeMm))
        }

        let gifts = buildGiftCandidates(
            lastSheetCount: rawSheets.last?.slots.count ?? 0,
            sheetIndex: max(0, rawSheets.count - 1),
            choice: choice, config: config
        )
        return LayoutSolverSupport.buildResult(
            rawSheets: rawSheets, config: config, giftCandidates: gifts, extraWarnings: extraWarnings
        )
    }

    private func makeGridSlot(
        sheetIdx: Int,
        localIdx: Int,
        occurrence: LayoutSolverSupport.SlotOccurrence,
        choice: LayoutSolverSupport.OrientationChoice,
        context: LayoutSolverSupport.ResolvedContext,
        config: LayoutSheetConfiguration
    ) -> PlacedPhotoSlot {
        let row = localIdx / choice.columns
        let col = localIdx % choice.columns
        let frame = RectMm(
            xMm: config.marginMm.left + Double(col) * (choice.width + config.gapBetweenPhotosMm),
            yMm: config.marginMm.top + Double(row) * (choice.height + config.gapBetweenPhotosMm),
            width: choice.width,
            height: choice.height
        )
        let maxBleed = occurrence.item.enableBleed ? config.bleedMarginMm : 0.0
        let halfGap = config.gapBetweenPhotosMm * 0.5
        let bleed = EdgeInsetsMm(
            top: min(maxBleed, min(frame.minY, row == 0 ? config.marginMm.top : halfGap)),
            left: min(maxBleed, min(frame.minX, col == 0 ? config.marginMm.left : halfGap)),
            bottom: min(maxBleed, min(
                max(0.0, context.paperSizeMm.height - frame.maxY),
                row == choice.rows - 1 ? config.marginMm.bottom : halfGap
            )),
            right: min(maxBleed, min(
                max(0.0, context.paperSizeMm.width - frame.maxX),
                col == choice.columns - 1 ? config.marginMm.right : halfGap
            ))
        )
        return LayoutSolverSupport.makeSlot(
            sheetIndex: sheetIdx, slotIndex: localIdx, item: occurrence.item,
            originOrderId: occurrence.originOrderId, frameMm: frame,
            isRotated90: choice.isRotated90, bleedInsets: bleed
        )
    }

    private func buildGiftCandidates(
        lastSheetCount: Int,
        sheetIndex: Int,
        choice: LayoutSolverSupport.OrientationChoice,
        config: LayoutSheetConfiguration
    ) -> [EmptySlotSuggestion] {
        guard config.suggestEmptySlotGifts, lastSheetCount < choice.capacity else { return [] }
        let pitchX = choice.width + config.gapBetweenPhotosMm
        let pitchY = choice.height + config.gapBetweenPhotosMm
        return (lastSheetCount..<min(choice.capacity, lastSheetCount + 2)).map { localIdx in
            let frame = RectMm(
                xMm: config.marginMm.left + Double(localIdx % choice.columns) * pitchX,
                yMm: config.marginMm.top + Double(localIdx / choice.columns) * pitchY,
                width: choice.width, height: choice.height
            )
            return EmptySlotSuggestion(
                id: "gift_\(sheetIndex)_\(localIdx)",
                sheetIndex: sheetIndex,
                candidateFrameMm: frame,
                message: "Empty slot available for complimentary seasonal frame gift."
            )
        }
    }

    private func solveShelfGrid(
        occurrences: [LayoutSolverSupport.SlotOccurrence],
        context: LayoutSolverSupport.ResolvedContext,
        config: LayoutSheetConfiguration,
        extraWarnings: [LayoutWarning]
    ) throws -> LayoutResult {
        let gap = config.gapBetweenPhotosMm
        let maxRight = config.marginMm.left + context.printableWidth + 1e-6
        let maxBottom = config.marginMm.top + context.printableHeight + 1e-6

        var rawSheets: [(slots: [PlacedPhotoSlot], paperSize: SizeMm)] = []
        var currentSlots: [PlacedPhotoSlot] = []
        var cursorX = config.marginMm.left
        var cursorY = config.marginMm.top
        var rowHeight = 0.0
        var sheetIdx = 0

        for occ in occurrences {
            let fit = try LayoutSolverSupport.fitSingleOrientation(
                for: occ.item, context: context, allowRotation: config.allowRotation
            )
            if cursorX + fit.width > maxRight && !currentSlots.isEmpty {
                cursorX = config.marginMm.left
                cursorY += rowHeight + gap
                rowHeight = 0.0
            }
            if cursorY + fit.height > maxBottom && !currentSlots.isEmpty {
                rawSheets.append((currentSlots, context.paperSizeMm))
                currentSlots = []
                sheetIdx += 1
                cursorX = config.marginMm.left
                cursorY = config.marginMm.top
                rowHeight = 0.0
            }

            let frame = RectMm(xMm: cursorX, yMm: cursorY, width: fit.width, height: fit.height)
            currentSlots.append(LayoutSolverSupport.makeSlot(
                sheetIndex: sheetIdx, slotIndex: currentSlots.count, item: occ.item,
                originOrderId: occ.originOrderId, frameMm: frame, isRotated90: fit.isRotated90,
                bleedInsets: shelfBleedInsets(frame: frame, item: occ.item, context: context, config: config)
            ))
            cursorX += fit.width + gap
            rowHeight = max(rowHeight, fit.height)
        }
        if !currentSlots.isEmpty { rawSheets.append((currentSlots, context.paperSizeMm)) }

        return LayoutSolverSupport.buildResult(
            rawSheets: rawSheets, config: config, giftCandidates: [], extraWarnings: extraWarnings
        )
    }

    private func shelfBleedInsets(
        frame: RectMm,
        item: OrderPhotoItem,
        context: LayoutSolverSupport.ResolvedContext,
        config: LayoutSheetConfiguration
    ) -> EdgeInsetsMm {
        let maxBleed = item.enableBleed ? config.bleedMarginMm : 0.0
        let halfGap = config.gapBetweenPhotosMm * 0.5
        let isFirstCol = abs(frame.minX - config.marginMm.left) <= 0.01
        let isFirstRow = abs(frame.minY - config.marginMm.top) <= 0.01
        return EdgeInsetsMm(
            top: min(maxBleed, min(frame.minY, isFirstRow ? config.marginMm.top : halfGap)),
            left: min(maxBleed, min(frame.minX, isFirstCol ? config.marginMm.left : halfGap)),
            bottom: min(maxBleed, min(max(0.0, context.paperSizeMm.height - frame.maxY), halfGap)),
            right: min(maxBleed, min(max(0.0, context.paperSizeMm.width - frame.maxX), halfGap))
        )
    }
}

/// Duplicates one source photo by `quantity`, or fills the first sheet when `quantity == 1`.
public struct RepeatSolver: LayoutSolverProtocol {
    public let fillFirstSheetWhenSingleQuantity: Bool

    public init(fillFirstSheetWhenSingleQuantity: Bool = true) {
        self.fillFirstSheetWhenSingleQuantity = fillFirstSheetWhenSingleQuantity
    }

    public func solve(items: [OrderPhotoItem], config: LayoutSheetConfiguration) throws -> LayoutResult {
        guard !items.isEmpty else { return LayoutSolverSupport.emptyResult() }
        let sorted = LayoutSolverSupport.stableSortBySlotOrder(items)
        let primary = sorted[0]
        let context = try LayoutSolverSupport.validateContext(config: config)
        let choice = try LayoutSolverSupport.bestGridOrientation(
            for: primary, context: context, config: config
        )

        let targetCount = (fillFirstSheetWhenSingleQuantity && primary.quantity <= 1)
            ? choice.capacity
            : primary.quantity
        let warnings = sorted.dropFirst().map { skipped in
            LayoutWarning(
                code: .itemSkipped,
                itemId: skipped.id,
                message: "Repeat mode replicates only the primary photo item."
            )
        }
        return try GridSolver().solveUniformCount(
            item: primary, count: targetCount, config: config, extraWarnings: warnings
        )
    }
}

/// Centers each photo inside the sheet's safe printable area (1 photo per sheet).
public struct SingleSolver: LayoutSolverProtocol {
    public init() {}

    public func solve(items: [OrderPhotoItem], config: LayoutSheetConfiguration) throws -> LayoutResult {
        guard !items.isEmpty else { return LayoutSolverSupport.emptyResult() }
        let context = try LayoutSolverSupport.validateContext(config: config)
        let sorted = LayoutSolverSupport.stableSortBySlotOrder(items)

        var rawSheets: [(slots: [PlacedPhotoSlot], paperSize: SizeMm)] = []
        var sheetIdx = 0

        for item in sorted {
            let fit = try LayoutSolverSupport.fitSingleOrientation(
                for: item, context: context, allowRotation: config.allowRotation
            )
            let frame = RectMm(
                xMm: config.marginMm.left + (context.printableWidth - fit.width) * 0.5,
                yMm: config.marginMm.top + (context.printableHeight - fit.height) * 0.5,
                width: fit.width,
                height: fit.height
            )
            let maxBleed = item.enableBleed ? config.bleedMarginMm : 0.0
            let bleedInsets = EdgeInsetsMm(
                top: min(maxBleed, max(0.0, frame.minY)),
                left: min(maxBleed, max(0.0, frame.minX)),
                bottom: min(maxBleed, max(0.0, context.paperSizeMm.height - frame.maxY)),
                right: min(maxBleed, max(0.0, context.paperSizeMm.width - frame.maxX))
            )

            for _ in 0..<max(1, item.quantity) {
                let slot = LayoutSolverSupport.makeSlot(
                    sheetIndex: sheetIdx, slotIndex: 0, item: item,
                    originOrderId: item.sourceOriginOrderId, frameMm: frame,
                    isRotated90: fit.isRotated90, bleedInsets: bleedInsets
                )
                rawSheets.append(([slot], context.paperSizeMm))
                sheetIdx += 1
            }
        }

        return LayoutSolverSupport.buildResult(rawSheets: rawSheets, config: config, giftCandidates: [])
    }
}

/// Packs leftover items from multiple origin orders onto shared sheets, tagging `originOrderId`.
public struct BatchCollector: LayoutSolverProtocol {
    public init() {}

    public func solve(items: [OrderPhotoItem], config: LayoutSheetConfiguration) throws -> LayoutResult {
        try GridSolver().solve(items: items, config: config, preserveOriginFallback: true)
    }
}
