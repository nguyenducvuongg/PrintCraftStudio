import CoreGraphics
import CryptoKit
import Foundation
@testable import PrintCraftAI
@testable import PrintCraftCore
import Testing

@Test func seedVR2EnforcesTilingFor7BAndLabColorPreservation() async throws {
    let arbiter = MemoryArbiter(systemPhysicalMemoryGb: 24.0, maxSafeAiBudgetGb: 17.5)
    let upscaler = SeedVR2MLXUpscaler(memoryArbiter: arbiter)
    let req7B = UpscaleRequest(
        itemId: "item_1",
        sourceURL: URL(fileURLWithPath: "/tmp/in.png"),
        scaleFactor: 2,
        tier: .seedVR2Restore,
        modelId: "seedvr2-7b-q4",
        preserveOriginalColorLab: true,
        enableVaeTiling: false,
        tileSizePx: 512
    )
    let effective = upscaler.resolvedRequest(req7B)
    #expect(effective.enableVaeTiling == true)
    #expect(effective.preserveOriginalColorLab == true)

    let req3B = UpscaleRequest(
        itemId: "item_2",
        sourceURL: URL(fileURLWithPath: "/tmp/in.png"),
        scaleFactor: 2,
        tier: .seedVR2Restore,
        modelId: "seedvr2-3b-mlx-int8",
        preserveOriginalColorLab: true,
        enableVaeTiling: false,
        tileSizePx: 512
    )
    #expect(upscaler.resolvedRequest(req3B).enableVaeTiling == false)
}

@Test func labColorMatcherRestoresShiftedSkinAndClothTonesUnderTwoDeltaUnits() throws {
    let original = try TestImageFixture.makeSkinAndClothCGImage(width: 96, height: 96)
    let shifted = try TestImageFixture.shiftImageColors(original, deltaR: 28, deltaG: -6, deltaB: -22)

    let origLab = try LabColorMatcher.averageLab(of: original)
    let shiftedLab = try LabColorMatcher.averageLab(of: shifted)
    #expect(abs(shiftedLab.a - origLab.a) > 5.0 || abs(shiftedLab.b - origLab.b) > 5.0)

    let matched = try LabColorMatcher.matchColor(upscaled: shifted, toOriginal: original)
    let matchedLab = try LabColorMatcher.averageLab(of: matched)

    #expect(abs(matchedLab.lightness - origLab.lightness) < 2.0)
    #expect(abs(matchedLab.a - origLab.a) < 2.0)
    #expect(abs(matchedLab.b - origLab.b) < 2.0)

    // Verify both top skin half and bottom cloth half stay closely aligned.
    let origSkin = try TestImageFixture.cropRegion(original, rect: CGRect(x: 0, y: 0, width: 96, height: 48))
    let matchedSkin = try TestImageFixture.cropRegion(matched, rect: CGRect(x: 0, y: 0, width: 96, height: 48))
    let skinOrigLab = try LabColorMatcher.averageLab(of: origSkin)
    let skinMatchedLab = try LabColorMatcher.averageLab(of: matchedSkin)
    #expect(abs(skinMatchedLab.lightness - skinOrigLab.lightness) < 2.0)
    #expect(abs(skinMatchedLab.a - skinOrigLab.a) < 2.0)
    #expect(abs(skinMatchedLab.b - skinOrigLab.b) < 2.0)

    // Solid zero-variance image + semi-transparent alpha are matched without NaN or alpha loss.
    let solidOrig = try TestImageFixture.makeSolidRgbaCGImage(width: 24, height: 24, rgba: (210, 160, 130, 128))
    let solidShifted = try TestImageFixture.makeSolidRgbaCGImage(width: 48, height: 48, rgba: (140, 190, 180, 128))
    let solidMatched = try LabColorMatcher.matchColor(upscaled: solidShifted, toOriginal: solidOrig)
    let solidOrigLab = try LabColorMatcher.averageLab(of: solidOrig)
    let solidMatchedLab = try LabColorMatcher.averageLab(of: solidMatched)
    #expect(abs(solidMatchedLab.lightness - solidOrigLab.lightness) < 2.0)
    #expect(abs(solidMatchedLab.a - solidOrigLab.a) < 2.0)
    #expect(abs(solidMatchedLab.b - solidOrigLab.b) < 2.0)
    let samplePixel = try TestImageFixture.pixelRGBA(in: solidMatched, x: 10, y: 10)
    #expect(samplePixel.a == 128)
}

@Test func fastBatchCoreMLUpscalerScales2xAnd4xWithoutMutatingSource() async throws {
    let tempDir = try TestImageFixture.makeTempDirectory()
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let sourceImage = try TestImageFixture.makeSkinAndClothCGImage(width: 48, height: 32)
    let sourceURL = try TestImageFixture.writePng(sourceImage, at: tempDir.appendingPathComponent("input.png"))
    let sourceHashBefore = SHA256.hash(data: try Data(contentsOf: sourceURL))

    let arbiter = MemoryArbiter(systemPhysicalMemoryGb: 24.0, maxSafeAiBudgetGb: 17.5)
    let upscaler = FastBatchCoreMLUpscaler(memoryArbiter: arbiter)

    let out2xURL = tempDir.appendingPathComponent("out_2x.png")
    let request2x = UpscaleRequest(
        itemId: "item_gfpgan",
        sourceURL: sourceURL,
        scaleFactor: 2,
        tier: .fastBatch,
        modelId: "gfpgan-face-restore-coreml",
        preserveOriginalColorLab: true,
        enableVaeTiling: false,
        tileSizePx: 512
    )
    let result2x = try await upscaler.upscale(request2x, outputURL: out2xURL) { _, _ in }
    #expect(result2x.inputWidth == 48 && result2x.inputHeight == 32)
    #expect(result2x.outputWidth == 96 && result2x.outputHeight == 64)
    let loaded2x = try TestImageFixture.loadCGImage(at: out2xURL)
    #expect(loaded2x.width == 96 && loaded2x.height == 64)

    let out4xURL = tempDir.appendingPathComponent("out_4x.png")
    let request4x = UpscaleRequest(
        itemId: "item_esrgan",
        sourceURL: sourceURL,
        scaleFactor: 4,
        tier: .fastBatch,
        modelId: "real-esrgan-x4-coreml",
        preserveOriginalColorLab: true,
        enableVaeTiling: false,
        tileSizePx: 512
    )
    let result4x = try await upscaler.upscale(request4x, outputURL: out4xURL) { _, _ in }
    #expect(result4x.outputWidth == 192 && result4x.outputHeight == 128)
    let loaded4x = try TestImageFixture.loadCGImage(at: out4xURL)
    #expect(loaded4x.width == 192 && loaded4x.height == 128)

    #expect(SHA256.hash(data: try Data(contentsOf: sourceURL)) == sourceHashBefore)

    let invalidScaleReq = UpscaleRequest(
        itemId: "item_bad_scale",
        sourceURL: sourceURL,
        scaleFactor: 3,
        tier: .fastBatch,
        modelId: "real-esrgan-x4-coreml",
        preserveOriginalColorLab: true,
        enableVaeTiling: false,
        tileSizePx: 512
    )
    await #expect(throws: AIError.unsupportedScaleFactor(3)) {
        _ = try await upscaler.upscale(invalidScaleReq, outputURL: tempDir.appendingPathComponent("bad.png")) { _, _ in
        }
    }
}

@Test func seedVR2TiledPipelinePreservesLabColorAndEvictsPreviousHeavyModel() async throws {
    let tempDir = try TestImageFixture.makeTempDirectory()
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let sourceImage = try TestImageFixture.makeSkinAndClothCGImage(width: 96, height: 64)
    let sourceURL = try TestImageFixture.writePng(sourceImage, at: tempDir.appendingPathComponent("portrait.png"))
    let origLab = try LabColorMatcher.averageLab(of: sourceImage)

    let arbiter = MemoryArbiter(systemPhysicalMemoryGb: 24.0, maxSafeAiBudgetGb: 17.5)
    let tracker = BackendEventTracker()
    let shiftingBackend = ColorShiftingSeedVR2Backend(tracker: tracker)
    let upscaler3B = SeedVR2MLXUpscaler(memoryArbiter: arbiter, backend: shiftingBackend)

    let out3B = tempDir.appendingPathComponent("seedvr2_3b.png")
    let req3B = UpscaleRequest(
        itemId: "item_3b",
        sourceURL: sourceURL,
        scaleFactor: 2,
        tier: .seedVR2Restore,
        modelId: "seedvr2-3b-mlx-int8",
        preserveOriginalColorLab: true,
        enableVaeTiling: true,
        tileSizePx: 64
    )
    let res3B = try await upscaler3B.upscale(req3B, outputURL: out3B) { _, _ in }
    #expect(res3B.usedVaeTiling == true)
    #expect(res3B.appliedLabColorMatch == true)
    #expect(res3B.outputWidth == 192 && res3B.outputHeight == 128)

    let outputCG = try TestImageFixture.loadCGImage(at: out3B)
    let outLab = try LabColorMatcher.averageLab(of: outputCG)
    #expect(abs(outLab.lightness - origLab.lightness) < 2.0)
    #expect(abs(outLab.a - origLab.a) < 2.0)
    #expect(abs(outLab.b - origLab.b) < 2.0)
    #expect(await arbiter.currentLoadedHeavyModelId == "seedvr2-3b-mlx-int8")

    // Default tiled CoreGraphics/CoreImage backend on a 2x2 tile grid preserves orientation & LAB color.
    let gridImage = try TestImageFixture.makeSkinAndClothCGImage(width: 96, height: 96)
    let gridURL = try TestImageFixture.writePng(gridImage, at: tempDir.appendingPathComponent("grid96.png"))
    let upscaler7B = SeedVR2MLXUpscaler(memoryArbiter: arbiter)
    let out7B = tempDir.appendingPathComponent("seedvr2_7b.png")
    let req7B = UpscaleRequest(
        itemId: "item_7b",
        sourceURL: gridURL,
        scaleFactor: 2,
        tier: .seedVR2Restore,
        modelId: "seedvr2-7b-q4",
        preserveOriginalColorLab: true,
        enableVaeTiling: false,
        tileSizePx: 48
    )
    let res7B = try await upscaler7B.upscale(req7B, outputURL: out7B) { _, _ in }
    #expect(res7B.usedVaeTiling == true)
    #expect(res7B.outputWidth == 192 && res7B.outputHeight == 192)
    let out7BCG = try TestImageFixture.loadCGImage(at: out7B)
    let topLeftPixel = try TestImageFixture.pixelRGBA(in: out7BCG, x: 16, y: 16)
    let bottomRightPixel = try TestImageFixture.pixelRGBA(in: out7BCG, x: 170, y: 170)
    #expect(topLeftPixel.r > topLeftPixel.b)
    #expect(bottomRightPixel.b > bottomRightPixel.r)
    #expect(await tracker.unloadCount == 1)
    #expect(await arbiter.currentLoadedHeavyModelId == "seedvr2-7b-q4")
}

@Test func upscalersValidateTierMismatchAndSafeMemoryBudget() async throws {
    let tempDir = try TestImageFixture.makeTempDirectory()
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let sourceImage = try TestImageFixture.makeCGImage(width: 32, height: 32, rgb: (180, 140, 120))
    let sourceURL = try TestImageFixture.writePng(sourceImage, at: tempDir.appendingPathComponent("budget.png"))

    let tightArbiter = MemoryArbiter(systemPhysicalMemoryGb: 16.0, maxSafeAiBudgetGb: 14.0)
    let seedVR2 = SeedVR2MLXUpscaler(memoryArbiter: tightArbiter)
    let fast = FastBatchCoreMLUpscaler(memoryArbiter: tightArbiter)

    let wrongTierFast = UpscaleRequest(
        itemId: "bad_tier_fast",
        sourceURL: sourceURL,
        scaleFactor: 2,
        tier: .seedVR2Restore,
        modelId: "real-esrgan-x4-coreml"
    )
    await #expect(throws: AIError.invalidUpscaleRequest("FastBatchCoreMLUpscaler only accepts .fastBatch requests.")) {
        _ = try await fast.upscale(wrongTierFast, outputURL: tempDir.appendingPathComponent("x1.png")) { _, _ in }
    }

    let wrongTierSeed = UpscaleRequest(
        itemId: "bad_tier_seed",
        sourceURL: sourceURL,
        scaleFactor: 2,
        tier: .fastBatch,
        modelId: "seedvr2-3b-mlx-int8"
    )
    await #expect(throws: AIError.invalidUpscaleRequest("SeedVR2MLXUpscaler only accepts .seedVR2Restore requests.")) {
        _ = try await seedVR2.upscale(wrongTierSeed, outputURL: tempDir.appendingPathComponent("x2.png")) { _, _ in }
    }

    let overBudgetReq = UpscaleRequest(
        itemId: "over_budget_7b",
        sourceURL: sourceURL,
        scaleFactor: 2,
        tier: .seedVR2Restore,
        modelId: "seedvr2-7b-q4"
    )
    await #expect(throws: AIError.exceedsSafeMemoryBudget) {
        _ = try await seedVR2.upscale(overBudgetReq, outputURL: tempDir.appendingPathComponent("x3.png")) { _, _ in }
    }
    #expect(await tightArbiter.hasActiveHeavyLease == false)
}

@Test func seedVR2ReleasesMemoryArbiterSlotOnCancellationAndBlocksConcurrentBusy() async throws {
    let tempDir = try TestImageFixture.makeTempDirectory()
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let sourceImage = try TestImageFixture.makeCGImage(width: 32, height: 32, rgb: (180, 140, 120))
    let sourceURL = try TestImageFixture.writePng(sourceImage, at: tempDir.appendingPathComponent("small.png"))

    let gate = AsyncInferenceGate()
    let blockingBackend = BlockingSeedVR2Backend(gate: gate)
    let arbiter = MemoryArbiter(systemPhysicalMemoryGb: 24.0, maxSafeAiBudgetGb: 17.5)
    let upscaler = SeedVR2MLXUpscaler(memoryArbiter: arbiter, backend: blockingBackend)

    let firstTask = Task {
        let req = UpscaleRequest(
            itemId: "item_first",
            sourceURL: sourceURL,
            scaleFactor: 2,
            tier: .seedVR2Restore,
            modelId: "seedvr2-3b-mlx-int8",
            preserveOriginalColorLab: true,
            enableVaeTiling: true,
            tileSizePx: 32
        )
        return try await upscaler.upscale(req, outputURL: tempDir.appendingPathComponent("first.png")) { _, _ in }
    }

    await gate.waitUntilStarted()
    #expect(await arbiter.hasActiveHeavyLease == true)

    let concurrentReq = UpscaleRequest(
        itemId: "item_second",
        sourceURL: sourceURL,
        scaleFactor: 2,
        tier: .seedVR2Restore,
        modelId: "seedvr2-3b-mlx-fp16",
        preserveOriginalColorLab: true,
        enableVaeTiling: true,
        tileSizePx: 32
    )
    await #expect(throws: AIError.modelBusy) {
        _ = try await upscaler.upscale(
            concurrentReq,
            outputURL: tempDir.appendingPathComponent("second.png")
        ) { _, _ in }
    }

    firstTask.cancel()
    let outcome = await firstTask.result
    switch outcome {
    case .success:
        Issue.record("Expected cancelled task to throw CancellationError")
    case .failure(let error):
        #expect(error is CancellationError)
    }

    #expect(await arbiter.hasActiveHeavyLease == false)

    // Subsequent run succeeds after slot was cleanly released on cancellation.
    let recoveryUpscaler = SeedVR2MLXUpscaler(memoryArbiter: arbiter)
    let recoveryResult = try await recoveryUpscaler.upscale(
        concurrentReq,
        outputURL: tempDir.appendingPathComponent("recovered.png")
    ) { _, _ in }
    #expect(recoveryResult.outputWidth == 64 && recoveryResult.outputHeight == 64)
}

private actor BackendEventTracker {
    var unloadCount = 0
    func markUnload() { unloadCount += 1 }
}

private struct ColorShiftingSeedVR2Backend: SeedVR2InferenceBackend {
    let tracker: BackendEventTracker

    func upscaleImage(
        _ sourceImage: CGImage,
        configuration: SeedVR2BackendConfiguration,
        onProgress: @Sendable (Double, String) -> Void
    ) async throws -> CGImage {
        let base = try await DefaultTiledSeedVR2Backend().upscaleImage(
            sourceImage,
            configuration: configuration,
            onProgress: onProgress
        )
        return try TestImageFixture.shiftImageColors(base, deltaR: 26, deltaG: -8, deltaB: -20)
    }

    func unloadCachedWeights() async {
        await tracker.markUnload()
    }
}

private actor AsyncInferenceGate {
    private var started = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func markStarted() {
        started = true
        let pending = waiters
        waiters.removeAll()
        pending.forEach { $0.resume() }
    }

    func waitUntilStarted() async {
        guard !started else { return }
        await withCheckedContinuation { waiters.append($0) }
    }
}

private struct BlockingSeedVR2Backend: SeedVR2InferenceBackend {
    let gate: AsyncInferenceGate

    func upscaleImage(
        _ sourceImage: CGImage,
        configuration: SeedVR2BackendConfiguration,
        onProgress: @Sendable (Double, String) -> Void
    ) async throws -> CGImage {
        await gate.markStarted()
        while !Task.isCancelled {
            try await Task.sleep(for: .milliseconds(20))
        }
        throw CancellationError()
    }

    func unloadCachedWeights() async {}
}
