import Foundation
@testable import PrintCraft3DBridge
import PrintCraftCore
import Testing

@Test func catalogIncludesAll6MacOSOpenSource3DEnginesAndDefaultsColabOff() async {
    let engines = OpenSourceMacOS3DModelCatalog.allModels
    #expect(engines.count == 6)
    #expect(engines.contains { $0.engine == .hunyuan3d2MiniTurbo && $0.isRecommendedDefault })
    #expect(engines.contains { $0.engine == .pixal3dMlx })
    #expect(engines.contains { $0.engine == .trellis512 })
    let probe = await Environment3DProbe.current().checkEnvironment()
    #expect(probe.isRemoteColabEnabledByDefault == false)
    #expect(Studio3DStep.allCases.count == 5)
    #expect(PrintStylePreset.allCases.contains(.turnaround2x2Ortho))
    #expect(PrintStylePreset.allCases.contains(.chibiVinylToy))
    #expect(GeminiConnectorMode.allCases.contains(.agyGoogleOnePro))
}

@Test func catalogMatchesPinnedIdsAndSha256Formats() {
    let models = OpenSourceMacOS3DModelCatalog.allModels
    let expectedIds: Set<String> = [
        "hunyuan3d-2mini-turbo",
        "hunyuan3d-2mv-turbo",
        "triposr",
        "triposg",
        "pixal3d-mlx",
        "trellis-512-mlx"
    ]
    #expect(Set(models.map(\.modelId)) == expectedIds)
    #expect(models.filter(\.isRecommendedDefault).count == 1)

    for entry in models {
        let installed = entry.toInstalledAIModel()
        #expect(installed.category == .gen3D)
        #expect(installed.status == .phase2Planned)
        #expect(entry.expectedSha256.count == 64)
        #expect(entry.downloadSourceUrl.hasPrefix("https://huggingface.co/"))
    }
}

@Test func geminiPrivacyConsentTokenEnforcesExplicitOptIn() throws {
    let now = Date(timeIntervalSince1970: 1_765_000_000)
    let validToken = CloudPrivacyConsentToken(
        grantedAt: now.addingTimeInterval(-30),
        scopeDescription: "Upload 1 portrait photo to generate 2x2 turnaround"
    )
    try validToken.validate(referenceDate: now)

    let request = CreativeImageRequest(
        sourceImageURL: URL(fileURLWithPath: "/tmp/portrait.png"),
        prompt: "Chibi vinyl toy turnaround",
        stylePreset: .turnaround2x2Ortho,
        targetAspectRatio: "1:1",
        targetDestination: .model3D,
        consentToken: validToken
    )
    try request.validateForUpload(mode: .agyGoogleOnePro, referenceDate: now)
    try request.validateForUpload(mode: .geminiApiKey, referenceDate: now)

    #expect(throws: GeminiCreativeSeamError.connectorDisabled) {
        try request.validateForUpload(mode: .disabled, referenceDate: now)
    }

    let emptyScope = CloudPrivacyConsentToken(grantedAt: now, scopeDescription: "   ")
    #expect(throws: GeminiCreativeSeamError.invalidPrivacyConsent) {
        try emptyScope.validate(referenceDate: now)
    }

    let expiredToken = CloudPrivacyConsentToken(
        grantedAt: now.addingTimeInterval(-3_600),
        scopeDescription: "Expired session consent"
    )
    #expect(throws: GeminiCreativeSeamError.invalidPrivacyConsent) {
        try expiredToken.validate(referenceDate: now)
    }
}

@Test func turnaroundCalibrationAndGenerationRequestValidation() throws {
    var calibration = TurnaroundSheetCalibration.defaultCalibration
    #expect(calibration.slotOrder == [.front, .left, .back, .right])
    #expect(calibration.isValidSlotOrder)
    calibration.swapLeftAndRight()
    #expect(calibration.slotOrder == [.front, .right, .back, .left])

    let validRequest = Generation3DRequest(
        projectId: "proj_0042",
        engine: .hunyuan3d2MiniTurbo,
        sourceImageURLs: [URL(fileURLWithPath: "/tmp/front.png")],
        prompt: "Cute robot toy",
        calibration: calibration,
        fromStep: .step1PromptOptimize,
        toStep: .step5ReconstructAndPostprocess,
        targetHeightMm: 120.0,
        outputDir: URL(fileURLWithPath: "/tmp/proj_0042")
    )
    try validRequest.validate()

    let badProject = Generation3DRequest(
        projectId: "../escape",
        engine: .hunyuan3d2MiniTurbo,
        sourceImageURLs: [URL(fileURLWithPath: "/tmp/front.png")],
        prompt: nil,
        calibration: nil,
        fromStep: .step1PromptOptimize,
        toStep: .step5ReconstructAndPostprocess,
        targetHeightMm: 100.0,
        outputDir: URL(fileURLWithPath: "/tmp/bad")
    )
    #expect(throws: StorageSecurityError.invalidProjectID) {
        try badProject.validate()
    }
}

@Test func seamProtocolsSupportSendableStubConformancesAndSandboxSafeProbe() async throws {
    let geminiStub = StubGeminiCreativeStudio()
    let status = await geminiStub.currentConnectorStatus()
    #expect(status.mode == .disabled)
    #expect(status.keychainService == AppPreferences.geminiKeychainService)

    let workerStub = StubGeneration3DWorker()
    let workerStatus = await workerStub.checkEnvironment()
    #expect(workerStatus.isRemoteColabEnabledByDefault == false)

    let prepStub = StubMeshPrintPrep()
    let splitRequest = PartSplitRequest(
        sourceMeshURL: URL(fileURLWithPath: "/tmp/model.stl"),
        planeNormal: SIMD3<Double>(0, 0, 1),
        planeOriginMm: SIMD3<Double>(0, 0, 50),
        cutRegion: .scopedBoundingBox(
            centerMm: SIMD3<Double>(0, 0, 50),
            extentsMm: SIMD3<Double>(40, 40, 40)
        ),
        connectorKind: .cylindricalPeg,
        clearanceToleranceMm: 0.20,
        exportPinsSeparatelyFlat: true
    )
    let splitResult = try await prepStub.splitMeshAndAddConnectors(
        splitRequest,
        outputDir: URL(fileURLWithPath: "/tmp/out")
    )
    #expect(splitResult.isWatertight)

    let isolatedProbe = Environment3DProbe(searchPaths: ["/nonexistent/bin"])
    let isolatedStatus = await isolatedProbe.checkEnvironment()
    #expect(isolatedStatus.isUvAvailable == false)
    #expect(isolatedStatus.isRemoteColabEnabledByDefault == false)

    #expect(OpenSourceMacOS3DModelCatalog.model(for: .hunyuan3d2MiniTurbo)?.isRecommendedDefault == true)
    #expect(OpenSourceMacOS3DModelCatalog.model(withId: "pixal3d-mlx")?.engine == .pixal3dMlx)
    #expect(GeminiConnectorPolicy.isValidConfirmedAgyBinaryPath("agy") == false)
    #expect(GeminiConnectorPolicy.isValidConfirmedAgyBinaryPath("/usr/bin/agy;rm -rf") == false)
    #expect(GeminiConnectorPolicy.isValidConfirmedAgyBinaryPath("/bin/sh") == false)
}

@Test func generationRequestRejectsInvalidRangesAndCalibration() {
    let invalidStep = Generation3DRequest(
        projectId: "proj_0001",
        engine: .tripoSR,
        sourceImageURLs: [URL(fileURLWithPath: "/tmp/a.png")],
        fromStep: .step4MultimodalViewQA,
        toStep: .step2Turnaround2x2,
        targetHeightMm: 100.0,
        outputDir: URL(fileURLWithPath: "/tmp/proj_0001")
    )
    #expect(throws: Seam3DError.invalidStepRange) {
        try invalidStep.validate()
    }

    let emptySources = Generation3DRequest(
        projectId: "proj_0001",
        engine: .tripoSR,
        sourceImageURLs: [],
        targetHeightMm: 100.0,
        outputDir: URL(fileURLWithPath: "/tmp/proj_0001")
    )
    #expect(throws: Seam3DError.emptySourceImages) {
        try emptySources.validate()
    }

    let badCalibration = TurnaroundSheetCalibration(slotOrder: [.front, .front, .back, .right])
    #expect(badCalibration.isValidSlotOrder == false)
    let badCalRequest = Generation3DRequest(
        projectId: "proj_0001",
        engine: .hunyuan3d2MvTurbo,
        sourceImageURLs: [URL(fileURLWithPath: "/tmp/sheet.png")],
        calibration: badCalibration,
        targetHeightMm: 100.0,
        outputDir: URL(fileURLWithPath: "/tmp/proj_0001")
    )
    #expect(throws: Seam3DError.invalidCalibration) {
        try badCalRequest.validate()
    }
}

private struct StubGeminiCreativeStudio: GeminiCreativeStudioProtocol {
    func currentConnectorStatus() async -> GeminiConnectorStatus {
        GeminiConnectorStatus(
            mode: .disabled,
            isConfigured: false,
            agyBinaryPath: nil,
            hasKeychainApiKey: false
        )
    }

    func generateOrTransformImage(
        _ request: CreativeImageRequest,
        outputURL: URL
    ) async throws -> CreativeImageResult {
        throw GeminiCreativeSeamError.phase2NotImplemented
    }
}

private struct StubGeneration3DWorker: Generation3DWorkerProtocol {
    func checkEnvironment() async -> Worker3DEnvironmentStatus {
        Worker3DEnvironmentStatus(
            uvPath: nil,
            cxxCompilerPath: nil,
            isXcodeCppAvailable: false,
            agyCliPath: nil,
            socketPath: "/tmp/worker3d.sock"
        )
    }

    func runGeneration(request: Generation3DRequest) -> AsyncThrowingStream<Generation3DProgressEvent, Error> {
        AsyncThrowingStream { continuation in
            continuation.finish(throwing: Seam3DError.phase2NotImplemented)
        }
    }

    func terminateIdleWorker() async {}
}

private struct StubMeshPrintPrep: MeshPrintPrepProtocol {
    func splitMeshAndAddConnectors(
        _ request: PartSplitRequest,
        outputDir: URL
    ) async throws -> PartSplitResult {
        PartSplitResult(
            exportedPartURLs: [outputDir.appendingPathComponent("part_a.stl")],
            exportedPinURLs: [outputDir.appendingPathComponent("pin_1.stl")],
            isWatertight: true
        )
    }

    func generateArticulatedJoint(
        _ request: JointPrepRequest,
        outputDir: URL
    ) async throws -> PartSplitResult {
        throw Seam3DError.phase3NotImplemented
    }
}
