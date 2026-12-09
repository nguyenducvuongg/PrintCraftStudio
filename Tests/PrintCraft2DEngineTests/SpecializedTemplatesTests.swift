@testable import PrintCraft2DEngine
@testable import PrintCraftCore
import Testing

@Test func id3x4AndPolaroidMiniMatchExactCardCounts() throws {
    let portrait = [OrderPhotoItem.fixture(id: "id", photoWidthMm: 30.0, photoHeightMm: 40.0, quantity: 49)]
    let a4Max = try SpecializedTemplateSolver.solveID3x4(
        items: portrait, paperSize: .a4, borderlessMax49: true
    )
    #expect(a4Max.totalSheetCount == 1 && a4Max.sheets[0].slots.count == 49)

    let p10x15Items = portrait.map { item -> OrderPhotoItem in
        var copy = item
        copy.quantity = 10
        return copy
    }
    let p10x15 = try SpecializedTemplateSolver.solveID3x4(
        items: p10x15Items, paperSize: .p10x15, borderlessMax49: true
    )
    #expect(p10x15.totalSheetCount == 1 && p10x15.sheets[0].slots.count == 10)
    #expect(p10x15.sheets[0].slots.allSatisfy { $0.isRotated90 })
    #expect(p10x15.sheets[0].slots.allSatisfy {
        abs($0.frameMm.width - 40.0) <= 0.01 && abs($0.frameMm.height - 30.0) <= 0.01
    })

    let polaroids = [
        OrderPhotoItem.fixture(
            id: "pol", photoWidthMm: 54.0, photoHeightMm: 86.0, quantity: 10, isPolaroidMini: true
        )
    ]
    let polRes = try SpecializedTemplateSolver.solvePolaroidMini(items: polaroids, borderStyle: .thickBase)
    #expect(polRes.totalSheetCount == 1 && polRes.sheets[0].slots.count == 10)
    #expect(polRes.sheets[0].slots[0].frameMm.size == SizeMm(width: 86.0, height: 54.0))
    #expect(polRes.sheets[0].slots.allSatisfy { $0.isRotated90 && $0.borderStyle == .thickBase })
}

@Test func id3x4Max49SharedCutLinesAndSafe36Margins() throws {
    let portrait = [OrderPhotoItem.fixture(id: "id49", photoWidthMm: 30.0, photoHeightMm: 40.0, quantity: 49)]
    let maxRes = try SpecializedTemplateSolver.solveID3x4(
        items: portrait, paperSize: .a4, borderlessMax49: true, cutLineStyle: .sharedCutLines
    )
    #expect(maxRes.warnings.contains { $0.code == .borderlessPrinterRequired })

    let verticalSegments = maxRes.cutMarksPerSheet[0].filter { abs($0.startMm.xMm - $0.endMm.xMm) < 0.01 }
    let verticalSeams = Set(verticalSegments.map { Int(($0.startMm.xMm * 100.0).rounded()) })
    #expect(verticalSeams.count == verticalSegments.count)
    #expect(verticalSeams.count == 6)

    for slot in maxRes.sheets[0].slots {
        #expect(abs(slot.frameMm.width - 30.0) <= 0.01 && abs(slot.frameMm.height - 40.0) <= 0.01)
        #expect(slot.bleedFrameMm == slot.frameMm)
        for seg in maxRes.cutMarksPerSheet[0] {
            #expect(!slot.frameMm.strictlyContainsInterior(segment: seg))
        }
    }

    let safeItems = [OrderPhotoItem.fixture(id: "id36", photoWidthMm: 30.0, photoHeightMm: 40.0, quantity: 36)]
    let safeRes = try SpecializedTemplateSolver.solveID3x4(
        items: safeItems, paperSize: .a4, borderlessMax49: false, cutLineStyle: .marginTicks
    )
    #expect(safeRes.totalSheetCount == 1 && safeRes.sheets[0].slots.count == 36)
    #expect(!safeRes.warnings.contains { $0.code == .borderlessPrinterRequired })
    for slot in safeRes.sheets[0].slots {
        #expect(slot.frameMm.minX >= 9.99 && slot.frameMm.maxX <= 200.01)
        #expect(slot.frameMm.minY >= 9.99 && slot.frameMm.maxY <= 287.01)
    }
}

@Test func polaroidMiniBordersInsetAndPolaroid6x9Preset() throws {
    let miniItems = [OrderPhotoItem.fixture(id: "m1", photoWidthMm: 54.0, photoHeightMm: 86.0, quantity: 10)]
    for style in [BorderStyle.thickBase, BorderStyle.thin, BorderStyle.none] {
        let res = try SpecializedTemplateSolver.solvePolaroidMini(items: miniItems, borderStyle: style)
        #expect(res.totalSheetCount == 1 && res.sheets[0].slots.count == 10)
        let first = res.sheets[0].slots[0]
        #expect(first.frameMm.size == SizeMm(width: 86.0, height: 54.0))
        #expect(first.borderStyle == style)
        #expect(first.isPolaroidMini)

        let inset = SpecializedTemplateSolver.insetContentRect(
            for: first.frameMm, borderStyle: style, isRotated90: first.isRotated90
        )
        #expect(inset.minX >= first.frameMm.minX && inset.maxX <= first.frameMm.maxX)
        #expect(inset.minY >= first.frameMm.minY && inset.maxY <= first.frameMm.maxY)
        if style == .none {
            #expect(inset == first.frameMm)
        } else {
            #expect(inset.areaMm2 < first.frameMm.areaMm2)
        }
    }

    let p6x9 = [OrderPhotoItem.fixture(id: "p69", photoWidthMm: 60.0, photoHeightMm: 90.0, quantity: 9)]
    let res6x9 = try SpecializedTemplateSolver.solvePolaroid6x9(items: p6x9, borderStyle: .thickBase)
    #expect(res6x9.totalSheetCount == 1 && res6x9.sheets[0].slots.count == 9)
    #expect(res6x9.sheets[0].slots[0].frameMm.size == SizeMm(width: 60.0, height: 90.0))
    #expect(res6x9.sheets[0].slots.allSatisfy { $0.borderStyle == .thickBase && !$0.isPolaroidMini })
}

@Test func photobooth4StripArrangesConsecutiveVerticalFrames() throws {
    let eightFrames = (0..<8).map { idx in
        OrderPhotoItem.fixture(id: "pb_\(idx)", photoWidthMm: 42.0, photoHeightMm: 31.5, quantity: 1)
    }
    let res10x15 = try SpecializedTemplateSolver.solvePhotoboothStrip(
        items: eightFrames, paperSize: .p10x15, cutLineStyle: .marginTicks
    )
    #expect(res10x15.totalSheetCount == 1)
    #expect(res10x15.sheets[0].slots.count == 8)
    assertStripConsecutive4Frames(Array(res10x15.sheets[0].slots[0..<4]))
    assertStripConsecutive4Frames(Array(res10x15.sheets[0].slots[4..<8]))

    let a4OneStrip = try SpecializedTemplateSolver.solvePhotoboothStrip(
        items: [OrderPhotoItem.fixture(id: "pb_single", photoWidthMm: 45.0, photoHeightMm: 31.5, quantity: 1)],
        paperSize: .a4
    )
    #expect(a4OneStrip.totalSheetCount == 1)
    #expect(a4OneStrip.sheets[0].slots.count == 4)
    assertStripConsecutive4Frames(a4OneStrip.sheets[0].slots)
    for seg in a4OneStrip.cutMarksPerSheet[0] {
        for slot in a4OneStrip.sheets[0].slots {
            #expect(!slot.frameMm.strictlyContainsInterior(segment: seg))
        }
    }
    let a4Full = try SpecializedTemplateSolver.solvePhotoboothStrip(
        items: (0..<32).map { OrderPhotoItem.fixture(id: "a4_\($0)", quantity: 1) },
        paperSize: .a4
    )
    #expect(a4Full.totalSheetCount == 1 && a4Full.sheets[0].slots.count == 32)
    for stripIdx in 0..<8 {
        assertStripConsecutive4Frames(Array(a4Full.sheets[0].slots[(stripIdx * 4)..<((stripIdx + 1) * 4)]))
    }

    let overflow50 = try SpecializedTemplateSolver.solveID3x4(
        items: [OrderPhotoItem.fixture(id: "id50", photoWidthMm: 30.0, photoHeightMm: 40.0, quantity: 50)],
        paperSize: .a4, borderlessMax49: true
    )
    #expect(overflow50.totalSheetCount == 2)
    #expect(overflow50.sheets[0].slots.count == 49 && overflow50.sheets[1].slots.count == 1)

    let a5Fallback = try SpecializedTemplateSolver.solveID3x4(
        items: [OrderPhotoItem.fixture(id: "id_a5", photoWidthMm: 30.0, photoHeightMm: 40.0, quantity: 16)],
        paperSize: .a5, borderlessMax49: false
    )
    #expect(a5Fallback.totalSheetCount >= 1 && a5Fallback.totalPlacedPhotos == 16)
}

@Test func emptySlotGiftDetectionAndAspectPreservingFrameScaling() throws {
    let partialItems = [OrderPhotoItem.fixture(id: "g", photoWidthMm: 60.0, photoHeightMm: 90.0, quantity: 7)]
    let cfg = LayoutSheetConfiguration.a4Standard(margin: 5.0, gap: 3.0, bleed: 1.5)
    let partialRes = try GridSolver().solve(items: partialItems, config: cfg)

    let suggestions = SpecializedTemplateSolver.detectEmptySlotGiftCandidates(
        in: partialRes,
        candidateSizeMm: SizeMm(width: 60.0, height: 90.0),
        marginMm: cfg.marginMm,
        gapMm: cfg.gapBetweenPhotosMm,
        maxSuggestions: 2
    )
    #expect(suggestions.count == 2)
    #expect(suggestions.allSatisfy { $0.sheetIndex == 0 })
    for idx in 0..<suggestions.count {
        let cand = suggestions[idx].candidateFrameMm
        for slot in partialRes.sheets[0].slots {
            #expect(!cand.intersects(slot.frameMm))
        }
        for otherIdx in (idx + 1)..<suggestions.count {
            #expect(!cand.intersects(suggestions[otherIdx].candidateFrameMm))
        }
    }

    let eightItems = [OrderPhotoItem.fixture(id: "g8", photoWidthMm: 60.0, photoHeightMm: 90.0, quantity: 8)]
    let eightRes = try GridSolver().solve(items: eightItems, config: cfg)
    let oneLeft = SpecializedTemplateSolver.detectEmptySlotGiftCandidates(
        in: eightRes, candidateSizeMm: SizeMm(width: 60.0, height: 90.0),
        marginMm: cfg.marginMm, gapMm: cfg.gapBetweenPhotosMm
    )
    #expect(oneLeft.count == 1)

    let emptyResult = LayoutSolverSupport.emptyResult()
    #expect(SpecializedTemplateSolver.detectEmptySlotGiftCandidates(
        in: emptyResult, candidateSizeMm: SizeMm(width: 60.0, height: 90.0),
        marginMm: cfg.marginMm, gapMm: cfg.gapBetweenPhotosMm
    ).isEmpty)

    let fullRes = try GridSolver().solve(
        items: [OrderPhotoItem.fixture(id: "full", photoWidthMm: 60.0, photoHeightMm: 90.0, quantity: 9)],
        config: cfg
    )
    #expect(SpecializedTemplateSolver.detectEmptySlotGiftCandidates(
        in: fullRes, candidateSizeMm: SizeMm(width: 60.0, height: 90.0),
        marginMm: cfg.marginMm, gapMm: cfg.gapBetweenPhotosMm
    ).isEmpty)
}

@Test func aspectPreservingFrameScalingCentersWithinTargetRect() {
    let target = RectMm(xMm: 10.0, yMm: 20.0, width: 100.0, height: 100.0)
    let portraitFrame = SpecializedTemplateSolver.computeAspectPreservingFrameRect(
        frameDesignAspectRatio: 2.0 / 3.0, targetPhotoRectMm: target
    )
    #expect(abs((portraitFrame.width / portraitFrame.height) - (2.0 / 3.0)) < 1e-6)
    #expect(abs(portraitFrame.midX - target.midX) < 1e-6 && abs(portraitFrame.midY - target.midY) < 1e-6)
    #expect(portraitFrame.width <= target.width + 1e-6 && portraitFrame.height <= target.height + 1e-6)

    let landscapeFrame = SpecializedTemplateSolver.computeAspectPreservingFrameRect(
        frameDesignAspectRatio: 3.0 / 2.0, targetPhotoRectMm: RectMm(xMm: 0.0, yMm: 0.0, width: 130.0, height: 180.0)
    )
    #expect(abs((landscapeFrame.width / landscapeFrame.height) - 1.5) < 1e-6)
    #expect(landscapeFrame.width <= 130.0 + 1e-6 && landscapeFrame.height <= 180.0 + 1e-6)
}

private func assertStripConsecutive4Frames(_ frames: [PlacedPhotoSlot]) {
    #expect(frames.count == 4)
    let baseX = frames[0].frameMm.minX
    let baseWidth = frames[0].frameMm.width
    let baseHeight = frames[0].frameMm.height
    for idx in 0..<frames.count {
        #expect(abs(frames[idx].frameMm.minX - baseX) <= 0.01)
        #expect(abs(frames[idx].frameMm.width - baseWidth) <= 0.01)
        #expect(abs(frames[idx].frameMm.height - baseHeight) <= 0.01)
        if idx > 0 {
            #expect(frames[idx].frameMm.minY > frames[idx - 1].frameMm.maxY + 0.5)
        }
    }
}
