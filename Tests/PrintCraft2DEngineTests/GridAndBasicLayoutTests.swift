@testable import PrintCraft2DEngine
@testable import PrintCraftCore
import Testing

@Test func gridSolverPlaces1000Photos6x9On112A4SheetsFast() throws {
    let items = (0..<1000).map { idx in
        OrderPhotoItem.fixture(id: "item_\(idx)", photoWidthMm: 60.0, photoHeightMm: 90.0, quantity: 1)
    }
    let config = LayoutSheetConfiguration(
        paperSize: .a4, customPaperDimensionsMm: nil, layoutMode: .grid,
        marginMm: EdgeInsetsMm(all: 5.0), gapBetweenPhotosMm: 3.0,
        bleedMarginMm: 1.5, hasCutLines: true, cutLineStyle: .marginTicks,
        cutLineThicknessPt: 0.35, cutLineContrastMode: .highContrastDualTone,
        manualCutOptimization: true, showMarginCutLabels: true,
        allowRotation: true, suggestEmptySlotGifts: false
    )

    let clock = ContinuousClock()
    var solved: LayoutResult?
    let elapsed = try clock.measure {
        solved = try GridSolver().solve(items: items, config: config)
    }
    let result = try #require(solved)

    #expect(elapsed < .milliseconds(250))
    #expect(result.totalPlacedPhotos == 1000)
    #expect(result.totalSheetCount == 112) // 9 photos per sheet -> 111*9 + 1
    #expect(result.sheets[0].slots.count == 9)
    #expect(result.sheets[111].slots.count == 1)
    #expect(result.cutMarksPerSheet.count == 112)
}

@Test func customPaperAndOptimalHandCutLinesAvoidPhotoInteriors() throws {
    let customItems = [OrderPhotoItem.fixture(id: "card", photoWidthMm: 63.0, photoHeightMm: 88.0, quantity: 4)]
    let throughCfg = LayoutSheetConfiguration(
        paperSize: .custom, customPaperDimensionsMm: SizeMm(width: 145.0, height: 195.0),
        layoutMode: .grid, marginMm: EdgeInsetsMm(all: 6.0), gapBetweenPhotosMm: 3.0,
        bleedMarginMm: 0.0, hasCutLines: true, cutLineStyle: .fullThroughLines,
        cutLineThicknessPt: 0.35, cutLineContrastMode: .highContrastDualTone,
        manualCutOptimization: true, showMarginCutLabels: true,
        allowRotation: false, suggestEmptySlotGifts: false
    )
    let res = try GridSolver().solve(items: customItems, config: throughCfg)
    #expect(res.totalSheetCount == 1)
    #expect(res.sheets[0].paperDimensionsMm == SizeMm(width: 145.0, height: 195.0))
    #expect(res.sheets[0].straightCutLineCount >= 4)
    for seg in res.cutMarksPerSheet[0] {
        for slot in res.sheets[0].slots {
            #expect(!slot.frameMm.strictlyContainsInterior(segment: seg))
        }
    }

    // Ruling 9: test deduplicated sharedCutLines at gap == 0 via GridSolver (49 x 30x40 mm on A4)
    let sharedConfig = LayoutSheetConfiguration(
        paperSize: .a4, customPaperDimensionsMm: nil, layoutMode: .grid,
        marginMm: EdgeInsetsMm(top: 5.5, left: 0.0, bottom: 5.5, right: 0.0),
        gapBetweenPhotosMm: 0.0, bleedMarginMm: 0.0, hasCutLines: true,
        cutLineStyle: .sharedCutLines, cutLineThicknessPt: 0.35,
        cutLineContrastMode: .highContrastDualTone, manualCutOptimization: true,
        showMarginCutLabels: true, allowRotation: false, suggestEmptySlotGifts: false
    )
    let id49 = try GridSolver().solve(
        items: [OrderPhotoItem.fixture(id: "id", photoWidthMm: 30.0, photoHeightMm: 40.0, quantity: 49)],
        config: sharedConfig
    )
    #expect(id49.totalSheetCount == 1)
    #expect(id49.sheets[0].slots.count == 49)

    let verticalSegments = id49.cutMarksPerSheet[0].filter { abs($0.startMm.xMm - $0.endMm.xMm) < 0.01 }
    let verticalSeams = Set(verticalSegments.map { Int(($0.startMm.xMm * 100.0).rounded()) })
    #expect(verticalSeams.count == verticalSegments.count)
    #expect(verticalSeams.count == 6)

    let horizontalSegments = id49.cutMarksPerSheet[0].filter { abs($0.startMm.yMm - $0.endMm.yMm) < 0.01 }
    let horizontalSeams = Set(horizontalSegments.map { Int(($0.startMm.yMm * 100.0).rounded()) })
    #expect(horizontalSeams.count == horizontalSegments.count)
    #expect(horizontalSeams.count == 8)

    for seg in id49.cutMarksPerSheet[0] {
        for slot in id49.sheets[0].slots {
            #expect(!slot.frameMm.strictlyContainsInterior(segment: seg))
        }
    }
}

@Test func unitConverterAndGeometryInvariants() throws {
    #expect(abs(UnitConverter.mmToPt(25.4) - 72.0) < 1e-9)
    #expect(abs(UnitConverter.ptToMm(72.0) - 25.4) < 1e-9)
    #expect(try PaperRegistry.resolveDimensions(for: .a4) == SizeMm(width: 210.0, height: 297.0))
    #expect(try PaperRegistry.resolveDimensions(for: .a5) == SizeMm(width: 148.0, height: 210.0))
    #expect(try PaperRegistry.resolveDimensions(for: .p10x15) == SizeMm(width: 100.0, height: 150.0))
    #expect(throws: LayoutError.self) {
        _ = try PaperRegistry.resolveDimensions(for: .custom, customDimensionsMm: nil)
    }

    let box = RectMm(xMm: 10.0, yMm: 10.0, width: 50.0, height: 70.0)
    let leftBoundary = CutMarkSegmentMm(
        startMm: PointMm(xMm: 10.0, yMm: 0.0),
        endMm: PointMm(xMm: 10.0, yMm: 100.0),
        kind: .fullThrough
    )
    let stoppedAbove = CutMarkSegmentMm(
        startMm: PointMm(xMm: 30.0, yMm: 0.0),
        endMm: PointMm(xMm: 30.0, yMm: 10.0),
        kind: .fullThrough
    )
    let crossesInterior = CutMarkSegmentMm(
        startMm: PointMm(xMm: 30.0, yMm: 0.0),
        endMm: PointMm(xMm: 30.0, yMm: 100.0),
        kind: .fullThrough
    )
    #expect(!box.strictlyContainsInterior(segment: leftBoundary))
    #expect(!box.strictlyContainsInterior(segment: stoppedAbove))
    #expect(box.strictlyContainsInterior(segment: crossesInterior))
}

@Test func cutMarkStylesPunchOutAndAvoidInteriors() throws {
    let topSlot = PlacedPhotoSlot(
        id: "s1", sheetIndex: 0, orderItemId: "a",
        frameMm: RectMm(xMm: 10.0, yMm: 10.0, width: 40.0, height: 40.0),
        bleedFrameMm: RectMm(xMm: 10.0, yMm: 10.0, width: 40.0, height: 40.0)
    )
    let rightTopSlot = PlacedPhotoSlot(
        id: "s2", sheetIndex: 0, orderItemId: "b",
        frameMm: RectMm(xMm: 54.0, yMm: 10.0, width: 40.0, height: 40.0),
        bleedFrameMm: RectMm(xMm: 54.0, yMm: 10.0, width: 40.0, height: 40.0)
    )
    let wideBottomSlot = PlacedPhotoSlot(
        id: "s3", sheetIndex: 0, orderItemId: "c",
        frameMm: RectMm(xMm: 10.0, yMm: 54.0, width: 84.0, height: 50.0),
        bleedFrameMm: RectMm(xMm: 10.0, yMm: 54.0, width: 84.0, height: 50.0)
    )
    let slots = [topSlot, rightTopSlot, wideBottomSlot]
    let paper = SizeMm(width: 120.0, height: 140.0)

    var cfg = LayoutSheetConfiguration.a4Standard(margin: 10.0, gap: 4.0, bleed: 0.0)
    cfg.cutLineStyle = .fullThroughLines
    let throughOut = CutMarksGenerator.generate(slots: slots, paperDimensionsMm: paper, config: cfg)
    for seg in throughOut.segments {
        for slot in slots {
            #expect(!slot.frameMm.strictlyContainsInterior(segment: seg))
        }
    }

    cfg.cutLineStyle = .marginTicks
    let ticksOut = CutMarksGenerator.generate(slots: slots, paperDimensionsMm: paper, config: cfg)
    #expect(!ticksOut.segments.isEmpty)
    for seg in ticksOut.segments {
        for slot in slots {
            #expect(!slot.frameMm.strictlyContainsInterior(segment: seg))
        }
    }

    cfg.cutLineStyle = .cornerTicks
    let cornerOut = CutMarksGenerator.generate(slots: slots, paperDimensionsMm: paper, config: cfg)
    #expect(!cornerOut.segments.isEmpty)
    for seg in cornerOut.segments {
        for slot in slots {
            #expect(!slot.frameMm.strictlyContainsInterior(segment: seg))
        }
    }

    cfg.hasCutLines = false
    let disabledOut = CutMarksGenerator.generate(slots: slots, paperDimensionsMm: paper, config: cfg)
    #expect(disabledOut.segments.isEmpty)
}

@Test func bleedClampingAndOversizeGuard() throws {
    let config = LayoutSheetConfiguration.a4Standard(margin: 4.0, gap: 1.0, bleed: 3.0)
    let items = [OrderPhotoItem.fixture(id: "p1", photoWidthMm: 60.0, photoHeightMm: 90.0, quantity: 4)]
    let res = try GridSolver().solve(items: items, config: config)
    let first = res.sheets[0].slots[0]
    #expect(abs((first.frameMm.minX - first.bleedFrameMm.minX) - 3.0) < 0.01)
    #expect(abs((first.bleedFrameMm.maxX - first.frameMm.maxX) - 0.5) < 0.01)

    let huge = [OrderPhotoItem.fixture(id: "too_big", photoWidthMm: 220.0, photoHeightMm: 310.0, quantity: 1)]
    #expect(throws: LayoutError.itemExceedsPrintableArea(itemId: "too_big")) {
        _ = try GridSolver().solve(items: huge, config: config)
    }

    var noRotateCfg = config
    noRotateCfg.allowRotation = false
    let landscape = [OrderPhotoItem.fixture(id: "wide", photoWidthMm: 250.0, photoHeightMm: 100.0, quantity: 1)]
    #expect(throws: LayoutError.itemExceedsPrintableArea(itemId: "wide")) {
        _ = try GridSolver().solve(items: landscape, config: noRotateCfg)
    }
    var rotateCfg = config
    rotateCfg.allowRotation = true
    let rotatedRes = try GridSolver().solve(items: landscape, config: rotateCfg)
    #expect(rotatedRes.sheets[0].slots[0].isRotated90)

    var invalidMargins = config
    invalidMargins.marginMm = EdgeInsetsMm(all: 120.0)
    #expect(throws: LayoutError.self) {
        _ = try GridSolver().solve(items: items, config: invalidMargins)
    }
}

@Test func repeatSingleAndBatchCollectorSolvers() throws {
    let baseCfg = LayoutSheetConfiguration.a4Standard(margin: 5.0, gap: 3.0, bleed: 1.5)

    let singleQtyItem = [OrderPhotoItem.fixture(id: "rep1", photoWidthMm: 60.0, photoHeightMm: 90.0, quantity: 1)]
    let fillRes = try RepeatSolver().solve(items: singleQtyItem, config: baseCfg)
    #expect(fillRes.totalSheetCount == 1)
    #expect(fillRes.totalPlacedPhotos == 9)

    let multiQtyItem = [OrderPhotoItem.fixture(id: "rep12", photoWidthMm: 60.0, photoHeightMm: 90.0, quantity: 12)]
    let twelveRes = try RepeatSolver().solve(items: multiQtyItem, config: baseCfg)
    #expect(twelveRes.totalSheetCount == 2)
    #expect(twelveRes.totalPlacedPhotos == 12)

    let singleRes = try SingleSolver().solve(items: singleQtyItem, config: baseCfg)
    #expect(singleRes.totalSheetCount == 1)
    #expect(singleRes.totalPlacedPhotos == 1)
    let centered = singleRes.sheets[0].slots[0].frameMm
    #expect(abs(centered.midX - 105.0) < 0.01)
    #expect(abs(centered.midY - 148.5) < 0.01)
    #expect(singleRes.sheets[0].straightCutLineCount == 4)

    let batchItems = [
        OrderPhotoItem.fixture(
            id: "b1", orderId: "ord_batch", sourceOriginOrderId: "ord_alpha",
            photoWidthMm: 60.0, photoHeightMm: 90.0, quantity: 2, slotOrder: 0
        ),
        OrderPhotoItem.fixture(
            id: "b2", orderId: "ord_batch", sourceOriginOrderId: "ord_beta",
            photoWidthMm: 100.0, photoHeightMm: 150.0, quantity: 1, slotOrder: 1
        )
    ]
    var batchCfg = baseCfg
    batchCfg.layoutMode = .batch
    let batchRes = try BatchCollector().solve(items: batchItems, config: batchCfg)
    #expect(batchRes.totalSheetCount == 1)
    #expect(batchRes.totalPlacedPhotos == 3)
    #expect(batchRes.sheets[0].slots.map(\.originOrderId) == ["ord_alpha", "ord_alpha", "ord_beta"])
    let placedSlots = batchRes.sheets[0].slots
    for idx in 0..<placedSlots.count {
        for otherIdx in (idx + 1)..<placedSlots.count {
            #expect(!placedSlots[idx].frameMm.intersects(placedSlots[otherIdx].frameMm))
        }
    }
}

@Test func orderConfigurationBridgeGiftCandidatesAndEmptyInput() throws {
    let emptyRes = try GridSolver().solve(items: [], config: .a4Standard())
    #expect(emptyRes.totalSheetCount == 0)
    #expect(emptyRes.totalPlacedPhotos == 0)

    let order = PrintOrder(
        id: "ord_custom_001",
        orderCode: "ORD-001",
        orderName: "Custom Card Run",
        paperSize: .custom,
        customPaperWidthMm: 145.0,
        customPaperHeightMm: 195.0,
        layoutMode: .grid,
        gapBetweenPhotosMm: 3.0,
        marginTopMm: 6.0,
        marginBottomMm: 6.0,
        marginLeftMm: 6.0,
        marginRightMm: 6.0,
        bleedMarginMm: 0.0,
        cutLineStyle: .fullThroughLines
    )
    let cfg = LayoutSheetConfiguration(order: order, allowRotation: false, suggestEmptySlotGifts: true)
    let items = [OrderPhotoItem.fixture(id: "c1", photoWidthMm: 63.0, photoHeightMm: 88.0, quantity: 1)]
    let res = try GridSolver().solve(items: items, config: cfg)
    #expect(res.totalSheetCount == 1)
    #expect(res.sheets[0].paperDimensionsMm == SizeMm(width: 145.0, height: 195.0))
    #expect(res.emptySlotGiftCandidates.count == 2)
}
