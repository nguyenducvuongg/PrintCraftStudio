import Foundation
import PrintCraftCore

/// Mixed-size 2D bin packing solver combining MaxRects-BSSF with guillotine strip passes.
public struct MultiSizeMaxRectsSolver: LayoutSolverProtocol {
    public init() {}

    public func solve(items: [OrderPhotoItem], config: LayoutSheetConfiguration) throws -> LayoutResult {
        guard !items.isEmpty else { return LayoutSolverSupport.emptyResult() }
        let context = try LayoutSolverSupport.validateContext(config: config)
        let sorted = LayoutSolverSupport.stableSortBySlotOrder(items)

        let occurrences = try expandAndValidateOccurrences(items: sorted, context: context, config: config)
        let candidatePlans = buildCandidatePlans(occurrences: occurrences, context: context, config: config)
        let winner = selectBestPlan(candidatePlans, context: context, config: config)

        let rawSheets = winner.sheets.enumerated().map { sheetIdx, boxes in
            let slots = boxes.enumerated().map { slotIdx, placed in
                makePlacedSlot(sheetIdx: sheetIdx, slotIdx: slotIdx, placed: placed, context: context, config: config)
            }
            return (slots: slots, paperSize: context.paperSizeMm)
        }
        let preliminary = LayoutSolverSupport.buildResult(rawSheets: rawSheets, config: config, giftCandidates: [])
        guard config.suggestEmptySlotGifts,
              let giftRef = sorted.min(by: { $0.photoWidthMm * $0.photoHeightMm < $1.photoWidthMm * $1.photoHeightMm })
        else { return preliminary }

        let gifts = SpecializedTemplateSolver.detectEmptySlotGiftCandidates(
            in: preliminary, for: giftRef, config: config, maxSuggestions: 2
        )
        guard !gifts.isEmpty else { return preliminary }
        return LayoutResult(
            sheets: preliminary.sheets, totalPlacedPhotos: preliminary.totalPlacedPhotos,
            totalSheetCount: preliminary.totalSheetCount,
            paperUtilizationPercent: preliminary.paperUtilizationPercent,
            paperWastePercent: preliminary.paperWastePercent,
            cutMarksPerSheet: preliminary.cutMarksPerSheet,
            emptySlotGiftCandidates: gifts, warnings: preliminary.warnings
        )
    }

    private func expandAndValidateOccurrences(
        items: [OrderPhotoItem],
        context: LayoutSolverSupport.ResolvedContext,
        config: LayoutSheetConfiguration
    ) throws -> [LayoutSolverSupport.SlotOccurrence] {
        var result: [LayoutSolverSupport.SlotOccurrence] = []
        for item in items {
            guard item.photoWidthMm.isFinite, item.photoHeightMm.isFinite,
                  item.photoWidthMm > 0.0, item.photoHeightMm > 0.0 else {
                throw LayoutError.itemExceedsPrintableArea(itemId: item.id)
            }
            _ = try LayoutSolverSupport.fitSingleOrientation(
                for: item, context: context, allowRotation: config.allowRotation
            )
            let origin = config.layoutMode == .batch
                ? (item.sourceOriginOrderId ?? (item.orderId.isEmpty ? nil : item.orderId))
                : item.sourceOriginOrderId
            result.append(contentsOf: Array(
                repeating: LayoutSolverSupport.SlotOccurrence(item: item, originOrderId: origin),
                count: max(1, item.quantity)
            ))
        }
        return result
    }

    private func buildCandidatePlans(
        occurrences: [LayoutSolverSupport.SlotOccurrence],
        context: LayoutSolverSupport.ResolvedContext,
        config: LayoutSheetConfiguration
    ) -> [PackingPlan] {
        let gap = config.gapBetweenPhotosMm
        let binSize = SizeMm(width: context.printableWidth + gap, height: context.printableHeight + gap)
        var plans = [
            ShelfStripPacker.pack(
                occurrences: occurrences, binSize: binSize, gap: gap,
                allowRotation: config.allowRotation, ordering: .areaDesc,
                policy: .maxRowFill, fillResidual: false
            ),
            ShelfStripPacker.pack(
                occurrences: occurrences, binSize: binSize, gap: gap,
                allowRotation: config.allowRotation, ordering: .areaDesc,
                policy: .minHeight, fillResidual: false
            )
        ]

        if occurrences.count <= 250 {
            plans.append(ShelfStripPacker.pack(
                occurrences: occurrences, binSize: binSize, gap: gap,
                allowRotation: config.allowRotation, ordering: .maxSideDesc,
                policy: .maxRowFill, fillResidual: true
            ))
            plans.append(MaxRectsPacker.packSorted(
                occurrences: occurrences, binSize: binSize, gap: gap,
                allowRotation: config.allowRotation, ordering: .areaDesc, metric: .bestShortSideFit
            ))
            plans.append(MaxRectsPacker.packSorted(
                occurrences: occurrences, binSize: binSize, gap: gap,
                allowRotation: config.allowRotation, ordering: .maxSideDesc, metric: .bestShortSideFit
            ))
            plans.append(MaxRectsPacker.packSorted(
                occurrences: occurrences, binSize: binSize, gap: gap,
                allowRotation: config.allowRotation, ordering: .areaDesc, metric: .bestAreaFit
            ))
            plans.append(MaxRectsPacker.packGlobalBestFit(
                occurrences: occurrences, binSize: binSize, gap: gap,
                allowRotation: config.allowRotation, metric: .bestShortSideFit
            ))
        }
        return plans
    }

    private func selectBestPlan(
        _ plans: [PackingPlan],
        context: LayoutSolverSupport.ResolvedContext,
        config: LayoutSheetConfiguration
    ) -> PackingPlan {
        guard let minSheetCount = plans.map(\.sheets.count).min() else {
            return PackingPlan(sheets: [])
        }
        let minimalPlans = plans.enumerated().filter { $0.element.sheets.count == minSheetCount }
        if minimalPlans.count == 1 {
            return minimalPlans[0].element
        }
        let scored = minimalPlans.map { idx, plan in
            scorePlan(plan, strategyIndex: idx, context: context, config: config)
        }
        return scored.min { lhs, rhs in
            isBetterScore(lhs, than: rhs, preferMinimalCuts: config.manualCutOptimization)
        }?.plan ?? minimalPlans[0].element
    }

    private func scorePlan(
        _ plan: PackingPlan,
        strategyIndex: Int,
        context: LayoutSolverSupport.ResolvedContext,
        config: LayoutSheetConfiguration
    ) -> ScoredPlan {
        var totalCuts = 0
        if config.hasCutLines {
            for boxes in plan.sheets {
                totalCuts += estimateStraightCutCount(boxes: boxes, context: context, config: config)
            }
        }
        let firstArea = plan.sheets.first?.reduce(0.0) { $0 + $1.trimWidth * $1.trimHeight } ?? 0.0
        return ScoredPlan(
            plan: plan, sheetCount: plan.sheets.count,
            straightCutCount: totalCuts, firstSheetUsedArea: firstArea, strategyIndex: strategyIndex
        )
    }

    private func estimateStraightCutCount(
        boxes: [PlacedBox],
        context: LayoutSolverSupport.ResolvedContext,
        config: LayoutSheetConfiguration
    ) -> Int {
        var xSet: Set<Int> = []
        var ySet: Set<Int> = []
        xSet.reserveCapacity(boxes.count * 2)
        ySet.reserveCapacity(boxes.count * 2)
        let marginLeft = config.marginMm.left
        let marginTop = config.marginMm.top
        let maxXBound = context.paperSizeMm.width - 0.01
        let maxYBound = context.paperSizeMm.height - 0.01

        for box in boxes {
            let minX = marginLeft + box.localX
            let maxX = minX + box.trimWidth
            let minY = marginTop + box.localY
            let maxY = minY + box.trimHeight
            if minX > 0.01 && minX < maxXBound { xSet.insert(Int((minX * 100.0).rounded())) }
            if maxX > 0.01 && maxX < maxXBound { xSet.insert(Int((maxX * 100.0).rounded())) }
            if minY > 0.01 && minY < maxYBound { ySet.insert(Int((minY * 100.0).rounded())) }
            if maxY > 0.01 && maxY < maxYBound { ySet.insert(Int((maxY * 100.0).rounded())) }
        }
        return xSet.count + ySet.count
    }

    private func isBetterScore(_ lhs: ScoredPlan, than rhs: ScoredPlan, preferMinimalCuts: Bool) -> Bool {
        if lhs.sheetCount != rhs.sheetCount { return lhs.sheetCount < rhs.sheetCount }
        if preferMinimalCuts && lhs.straightCutCount != rhs.straightCutCount {
            return lhs.straightCutCount < rhs.straightCutCount
        }
        if abs(lhs.firstSheetUsedArea - rhs.firstSheetUsedArea) > 1.0 {
            return lhs.firstSheetUsedArea > rhs.firstSheetUsedArea
        }
        if lhs.straightCutCount != rhs.straightCutCount { return lhs.straightCutCount < rhs.straightCutCount }
        return lhs.strategyIndex < rhs.strategyIndex
    }

    private func makePlacedSlot(
        sheetIdx: Int,
        slotIdx: Int,
        placed: PlacedBox,
        context: LayoutSolverSupport.ResolvedContext,
        config: LayoutSheetConfiguration
    ) -> PlacedPhotoSlot {
        let frame = RectMm(
            xMm: config.marginMm.left + placed.localX,
            yMm: config.marginMm.top + placed.localY,
            width: placed.trimWidth,
            height: placed.trimHeight
        )
        let bleed = computeBleedInsets(
            frame: frame, item: placed.occurrence.item, context: context, config: config
        )
        return LayoutSolverSupport.makeSlot(
            sheetIndex: sheetIdx, slotIndex: slotIdx, item: placed.occurrence.item,
            originOrderId: placed.occurrence.originOrderId, frameMm: frame,
            isRotated90: placed.isRotated90, bleedInsets: bleed
        )
    }

    private func computeBleedInsets(
        frame: RectMm,
        item: OrderPhotoItem,
        context: LayoutSolverSupport.ResolvedContext,
        config: LayoutSheetConfiguration
    ) -> EdgeInsetsMm {
        let maxBleed = item.enableBleed ? config.bleedMarginMm : 0.0
        guard maxBleed > 0.0 else { return EdgeInsetsMm.zero }
        let halfGap = config.gapBetweenPhotosMm * 0.5
        let eps = 0.01
        let isLeftOuter = abs(frame.minX - config.marginMm.left) <= eps
        let isTopOuter = abs(frame.minY - config.marginMm.top) <= eps
        let isRightOuter = abs((context.paperSizeMm.width - config.marginMm.right) - frame.maxX) <= eps
        let isBottomOuter = abs((context.paperSizeMm.height - config.marginMm.bottom) - frame.maxY) <= eps

        return EdgeInsetsMm(
            top: min(maxBleed, min(frame.minY, isTopOuter ? config.marginMm.top : halfGap)),
            left: min(maxBleed, min(frame.minX, isLeftOuter ? config.marginMm.left : halfGap)),
            bottom: min(maxBleed, min(
                max(0.0, context.paperSizeMm.height - frame.maxY),
                isBottomOuter ? config.marginMm.bottom : halfGap
            )),
            right: min(maxBleed, min(
                max(0.0, context.paperSizeMm.width - frame.maxX),
                isRightOuter ? config.marginMm.right : halfGap
            ))
        )
    }
}

// MARK: - Internal Packing Passes

struct PlacedBox {
    let occurrence: LayoutSolverSupport.SlotOccurrence
    let localX: Double
    let localY: Double
    let trimWidth: Double
    let trimHeight: Double
    let isRotated90: Bool

    init(occ: LayoutSolverSupport.SlotOccurrence, candidate: PlacementCandidate) {
        self.occurrence = occ
        self.localX = candidate.rect.minX
        self.localY = candidate.rect.minY
        self.trimWidth = candidate.trimWidth
        self.trimHeight = candidate.trimHeight
        self.isRotated90 = candidate.isRotated90
    }

    init(
        occurrence: LayoutSolverSupport.SlotOccurrence,
        localX: Double, localY: Double, trimWidth: Double, trimHeight: Double, isRotated90: Bool
    ) {
        self.occurrence = occurrence
        self.localX = localX
        self.localY = localY
        self.trimWidth = trimWidth
        self.trimHeight = trimHeight
        self.isRotated90 = isRotated90
    }
}

struct PackingPlan {
    let sheets: [[PlacedBox]]
}

private struct ScoredPlan {
    let plan: PackingPlan
    let sheetCount: Int
    let straightCutCount: Int
    let firstSheetUsedArea: Double
    let strategyIndex: Int
}

enum ItemSortOrdering {
    case areaDesc
    case maxSideDesc

    func sort(_ occurrences: [LayoutSolverSupport.SlotOccurrence]) -> [LayoutSolverSupport.SlotOccurrence] {
        occurrences.enumerated().sorted { lhs, rhs in
            let lItem = lhs.element.item
            let rItem = rhs.element.item
            let lMax = max(lItem.photoWidthMm, lItem.photoHeightMm)
            let rMax = max(rItem.photoWidthMm, rItem.photoHeightMm)
            let lArea = lItem.photoWidthMm * lItem.photoHeightMm
            let rArea = rItem.photoWidthMm * rItem.photoHeightMm

            switch self {
            case .areaDesc:
                if abs(lArea - rArea) > 0.01 { return lArea > rArea }
                if abs(lMax - rMax) > 0.01 { return lMax > rMax }
            case .maxSideDesc:
                if abs(lMax - rMax) > 0.01 { return lMax > rMax }
                if abs(lArea - rArea) > 0.01 { return lArea > rArea }
            }
            return lhs.offset < rhs.offset
        }.map(\.element)
    }
}

private enum MaxRectsPacker {
    static func packSorted(
        occurrences: [LayoutSolverSupport.SlotOccurrence],
        binSize: SizeMm,
        gap: Double,
        allowRotation: Bool,
        ordering: ItemSortOrdering,
        metric: PlacementMetric
    ) -> PackingPlan {
        var bins: [(bin: FreeRectBin, boxes: [PlacedBox])] = []
        for occ in ordering.sort(occurrences) {
            if let placedIdx = bins.indices.first(where: { binIdx in
                guard let cand = bins[binIdx].bin.bestPlacement(
                    trimWidth: occ.item.photoWidthMm, trimHeight: occ.item.photoHeightMm,
                    gap: gap, allowRotation: allowRotation, metric: metric
                ) else { return false }
                bins[binIdx].bin.subtract(placed: cand.rect)
                bins[binIdx].boxes.append(PlacedBox(occ: occ, candidate: cand))
                return true
            }) {
                _ = placedIdx
                continue
            }
            var newBin = FreeRectBin(size: binSize)
            if let cand = newBin.bestPlacement(
                trimWidth: occ.item.photoWidthMm, trimHeight: occ.item.photoHeightMm,
                gap: gap, allowRotation: allowRotation, metric: metric
            ) {
                newBin.subtract(placed: cand.rect)
                bins.append((newBin, [PlacedBox(occ: occ, candidate: cand)]))
            }
        }
        return PackingPlan(sheets: bins.map(\.boxes))
    }

    static func packGlobalBestFit(
        occurrences: [LayoutSolverSupport.SlotOccurrence],
        binSize: SizeMm,
        gap: Double,
        allowRotation: Bool,
        metric: PlacementMetric
    ) -> PackingPlan {
        var remaining = ItemSortOrdering.areaDesc.sort(occurrences)
        var sheets: [[PlacedBox]] = []
        while !remaining.isEmpty {
            var bin = FreeRectBin(size: binSize)
            var boxes: [PlacedBox] = []
            while let match = findBestRemaining(
                in: remaining, bin: bin, gap: gap, allowRotation: allowRotation, metric: metric
            ) {
                let occ = remaining.remove(at: match.index)
                bin.subtract(placed: match.candidate.rect)
                boxes.append(PlacedBox(occ: occ, candidate: match.candidate))
            }
            sheets.append(boxes)
        }
        return PackingPlan(sheets: sheets)
    }

    private static func findBestRemaining(
        in remaining: [LayoutSolverSupport.SlotOccurrence],
        bin: FreeRectBin,
        gap: Double,
        allowRotation: Bool,
        metric: PlacementMetric
    ) -> (index: Int, candidate: PlacementCandidate)? {
        var seenSizes: Set<String> = []
        var bestMatch: (index: Int, candidate: PlacementCandidate)?
        for (idx, occ) in remaining.enumerated() {
            let widthKey = Int((occ.item.photoWidthMm * 100.0).rounded())
            let heightKey = Int((occ.item.photoHeightMm * 100.0).rounded())
            let key = "\(widthKey)x\(heightKey)"
            guard seenSizes.insert(key).inserted else { continue }
            guard let cand = bin.bestPlacement(
                trimWidth: occ.item.photoWidthMm, trimHeight: occ.item.photoHeightMm,
                gap: gap, allowRotation: allowRotation, metric: metric
            ) else { continue }
            if isCandidateBetter(cand, than: bestMatch?.candidate) {
                bestMatch = (idx, cand)
            }
        }
        return bestMatch
    }

    private static func isCandidateBetter(
        _ candidate: PlacementCandidate,
        than current: PlacementCandidate?
    ) -> Bool {
        guard let current else { return true }
        if abs(candidate.primaryScore - current.primaryScore) > FreeRectBin.fitEpsilon {
            return candidate.primaryScore < current.primaryScore
        }
        return candidate.secondaryScore < current.secondaryScore - FreeRectBin.fitEpsilon
    }
}
