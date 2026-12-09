@testable import PrintCraft2DEngine
@testable import PrintCraftCore
import Testing

@Test func multiSizeAchieves76To91PercentUtilizationAndRejectsOversize() throws {
    let mixedItems = [
        OrderPhotoItem.fixture(id: "a", photoWidthMm: 60.0, photoHeightMm: 90.0, quantity: 3),
        OrderPhotoItem.fixture(id: "b", photoWidthMm: 100.0, photoHeightMm: 150.0, quantity: 2),
        OrderPhotoItem.fixture(id: "c", photoWidthMm: 30.0, photoHeightMm: 40.0, quantity: 4)
    ]
    let cfg = LayoutSheetConfiguration(
        paperSize: .a4, customPaperDimensionsMm: nil, layoutMode: .multiSize,
        marginMm: EdgeInsetsMm(all: 4.0), gapBetweenPhotosMm: 2.0,
        bleedMarginMm: 1.0, hasCutLines: true, cutLineStyle: .marginTicks,
        cutLineThicknessPt: 0.35, cutLineContrastMode: .highContrastDualTone,
        manualCutOptimization: true, showMarginCutLabels: true,
        allowRotation: true, suggestEmptySlotGifts: true
    )
    let res = try MultiSizeMaxRectsSolver().solve(items: mixedItems, config: cfg)
    #expect(res.totalSheetCount == 1)
    #expect(res.totalPlacedPhotos == 9)
    #expect(res.paperUtilizationPercent >= 76.0 && res.paperUtilizationPercent <= 91.0)
    #expect(res.sheets[0].straightCutLineCount > 0)
    assertSheetGeometryValid(sheet: res.sheets[0], cutMarks: res.cutMarksPerSheet[0], minGapMm: 2.0, maxBleedMm: 1.0)

    let huge = [OrderPhotoItem.fixture(id: "oversize", photoWidthMm: 250.0, photoHeightMm: 320.0, quantity: 1)]
    #expect(throws: LayoutError.itemExceedsPrintableArea(itemId: "oversize")) {
        _ = try MultiSizeMaxRectsSolver().solve(items: huge, config: cfg)
    }
}

@Test func multiSize5x60x90And3x130x180Achieves76To91PercentOn2A4Sheets() throws {
    let specMix = [
        OrderPhotoItem.fixture(id: "small", photoWidthMm: 60.0, photoHeightMm: 90.0, quantity: 5),
        OrderPhotoItem.fixture(id: "large", photoWidthMm: 130.0, photoHeightMm: 180.0, quantity: 3)
    ]
    let standardCfg = LayoutSheetConfiguration(
        paperSize: .a4, customPaperDimensionsMm: nil, layoutMode: .multiSize,
        marginMm: EdgeInsetsMm(all: 5.0), gapBetweenPhotosMm: 3.0,
        bleedMarginMm: 2.5, hasCutLines: true, cutLineStyle: .fullThroughLines,
        cutLineThicknessPt: 0.35, cutLineContrastMode: .highContrastDualTone,
        manualCutOptimization: true, showMarginCutLabels: true,
        allowRotation: true, suggestEmptySlotGifts: false
    )
    let res = try MultiSizeMaxRectsSolver().solve(items: specMix, config: standardCfg)
    #expect(res.totalSheetCount == 2)
    #expect(res.totalPlacedPhotos == 8)
    #expect(res.paperUtilizationPercent >= 76.0 && res.paperUtilizationPercent <= 91.0)
    #expect(res.paperWastePercent <= 24.0)

    for (idx, sheet) in res.sheets.enumerated() {
        assertSheetGeometryValid(
            sheet: sheet,
            cutMarks: res.cutMarksPerSheet[idx],
            minGapMm: 3.0,
            maxBleedMm: 2.5
        )
    }
}

@Test func multiSizeBatchOriginIdsManualCutOptimizationAndGiftSuggestions() throws {
    let batchItems = [
        OrderPhotoItem.fixture(
            id: "o1_a", orderId: "ord_batch_main", sourceOriginOrderId: "ord_alpha",
            photoWidthMm: 100.0, photoHeightMm: 150.0, quantity: 1, slotOrder: 0
        ),
        OrderPhotoItem.fixture(
            id: "o2_b", orderId: "ord_batch_main", sourceOriginOrderId: "ord_beta",
            photoWidthMm: 60.0, photoHeightMm: 90.0, quantity: 3, slotOrder: 1
        ),
        OrderPhotoItem.fixture(
            id: "o3_c", orderId: "ord_fallback", sourceOriginOrderId: nil,
            photoWidthMm: 30.0, photoHeightMm: 40.0, quantity: 2, slotOrder: 2
        )
    ]
    let cfg = LayoutSheetConfiguration(
        paperSize: .a4, customPaperDimensionsMm: nil, layoutMode: .batch,
        marginMm: EdgeInsetsMm(all: 4.0), gapBetweenPhotosMm: 2.0,
        bleedMarginMm: 1.0, hasCutLines: true, cutLineStyle: .marginTicks,
        cutLineThicknessPt: 0.35, cutLineContrastMode: .highContrastDualTone,
        manualCutOptimization: true, showMarginCutLabels: true,
        allowRotation: true, suggestEmptySlotGifts: true
    )

    let res = try MultiSizeMaxRectsSolver().solve(items: batchItems, config: cfg)
    #expect(res.totalSheetCount == 1)
    #expect(res.totalPlacedPhotos == 6)

    let alphaSlots = res.sheets[0].slots.filter { $0.originOrderId == "ord_alpha" }
    let betaSlots = res.sheets[0].slots.filter { $0.originOrderId == "ord_beta" }
    let fallbackSlots = res.sheets[0].slots.filter { $0.originOrderId == "ord_fallback" }
    #expect(alphaSlots.count == 1)
    #expect(betaSlots.count == 3)
    #expect(fallbackSlots.count == 2)
    #expect(!res.emptySlotGiftCandidates.isEmpty)
    #expect(res.emptySlotGiftCandidates.count <= 2)

    let empty = try MultiSizeMaxRectsSolver().solve(items: [], config: cfg)
    #expect(empty.totalSheetCount == 0)
    #expect(empty.totalPlacedPhotos == 0)
}

@Test func multiSizeRotationDisabledManualCutToggleAndLargeBatchSpeed() throws {
    let items = [
        OrderPhotoItem.fixture(id: "a", photoWidthMm: 60.0, photoHeightMm: 90.0, quantity: 3),
        OrderPhotoItem.fixture(id: "b", photoWidthMm: 100.0, photoHeightMm: 150.0, quantity: 2),
        OrderPhotoItem.fixture(id: "c", photoWidthMm: 30.0, photoHeightMm: 40.0, quantity: 4)
    ]
    var noRotCfg = LayoutSheetConfiguration(
        paperSize: .a4, customPaperDimensionsMm: nil, layoutMode: .multiSize,
        marginMm: EdgeInsetsMm(all: 4.0), gapBetweenPhotosMm: 2.0,
        bleedMarginMm: 1.0, hasCutLines: true, cutLineStyle: .fullThroughLines,
        cutLineThicknessPt: 0.35, cutLineContrastMode: .highContrastDualTone,
        manualCutOptimization: true, showMarginCutLabels: true,
        allowRotation: false, suggestEmptySlotGifts: false
    )
    let noRotRes = try MultiSizeMaxRectsSolver().solve(items: items, config: noRotCfg)
    #expect(noRotRes.totalSheetCount == 1)
    #expect(noRotRes.sheets[0].slots.allSatisfy { !$0.isRotated90 })
    #expect(noRotRes.paperUtilizationPercent >= 76.0 && noRotRes.paperUtilizationPercent <= 91.0)

    noRotCfg.manualCutOptimization = false
    let unoptRes = try MultiSizeMaxRectsSolver().solve(items: items, config: noRotCfg)
    #expect(noRotRes.sheets[0].straightCutLineCount <= unoptRes.sheets[0].straightCutLineCount)

    let thousandMixed = [
        OrderPhotoItem.fixture(id: "k1", photoWidthMm: 60.0, photoHeightMm: 90.0, quantity: 600),
        OrderPhotoItem.fixture(id: "k2", photoWidthMm: 30.0, photoHeightMm: 40.0, quantity: 400)
    ]
    let clock = ContinuousClock()
    var batchRes: LayoutResult?
    let elapsed = try clock.measure {
        batchRes = try MultiSizeMaxRectsSolver().solve(items: thousandMixed, config: noRotCfg)
    }
    let solved = try #require(batchRes)
    #expect(elapsed < .milliseconds(500))
    #expect(solved.totalPlacedPhotos == 1000)
}

private func assertSheetGeometryValid(
    sheet: LayoutSheet,
    cutMarks: [CutMarkSegmentMm],
    minGapMm: Double,
    maxBleedMm: Double
) {
    let slots = sheet.slots
    for idx in 0..<slots.count {
        let slot = slots[idx]
        #expect(slot.frameMm.minX >= -0.01 && slot.frameMm.minY >= -0.01)
        #expect(slot.frameMm.maxX <= sheet.paperDimensionsMm.width + 0.01)
        #expect(slot.frameMm.maxY <= sheet.paperDimensionsMm.height + 0.01)

        let leftBleed = slot.frameMm.minX - slot.bleedFrameMm.minX
        let rightBleed = slot.bleedFrameMm.maxX - slot.frameMm.maxX
        let topBleed = slot.frameMm.minY - slot.bleedFrameMm.minY
        let bottomBleed = slot.bleedFrameMm.maxY - slot.frameMm.maxY
        #expect(leftBleed >= -0.01 && leftBleed <= maxBleedMm + 0.01)
        #expect(rightBleed >= -0.01 && rightBleed <= maxBleedMm + 0.01)
        #expect(topBleed >= -0.01 && topBleed <= maxBleedMm + 0.01)
        #expect(bottomBleed >= -0.01 && bottomBleed <= maxBleedMm + 0.01)

        for otherIdx in (idx + 1)..<slots.count {
            let other = slots[otherIdx]
            #expect(!slot.frameMm.intersects(other.frameMm))
            #expect(!slot.bleedFrameMm.intersects(other.bleedFrameMm))
            let gapX = max(other.frameMm.minX - slot.frameMm.maxX, slot.frameMm.minX - other.frameMm.maxX)
            let gapY = max(other.frameMm.minY - slot.frameMm.maxY, slot.frameMm.minY - other.frameMm.maxY)
            #expect(max(gapX, gapY) >= minGapMm - 0.01)
        }
        for seg in cutMarks {
            #expect(!slot.frameMm.strictlyContainsInterior(segment: seg))
        }
    }
}
