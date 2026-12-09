import Foundation
import PrintCraftCore

/// Supported 3D reconstruction engines in Phase 2 (`form3d` parity + Apple Silicon MLX).
public enum Model3DEngineKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case hunyuan3d2MiniTurbo = "hunyuan3d-2mini-turbo"
    case hunyuan3d2MvTurbo = "hunyuan3d-2mv-turbo"
    case tripoSR = "triposr"
    case tripoSG = "triposg"
    case pixal3dMlx = "pixal3d-mlx"
    case trellis512 = "trellis-512-mlx"
    case remoteColab = "remote-colab-tunnel"

    public static var localMacOSEngines: [Model3DEngineKind] {
        [
            .hunyuan3d2MiniTurbo,
            .hunyuan3d2MvTurbo,
            .tripoSR,
            .tripoSG,
            .pixal3dMlx,
            .trellis512
        ]
    }
}

/// Five-step `form3d` Studio pipeline stages.
public enum Studio3DStep: Int, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case step1PromptOptimize = 1
    case step2Turnaround2x2 = 2
    case step3SliceAndRemoveBg = 3
    case step4MultimodalViewQA = 4
    case step5ReconstructAndPostprocess = 5
}

/// Shading modes for the Phase 2 120Hz Metal/SceneKit 3D viewport.
public enum ViewportShadingMode: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case studio
    case clay
    case wireframe
}

/// Orthographic camera presets synced between 2D turnaround views and 3D viewport.
public enum OrthoCameraView: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case front
    case left
    case back
    case right
}

/// Calibration parameters for slicing and normalizing a 2x2 orthographic turnaround sheet.
public struct TurnaroundSheetCalibration: Sendable, Codable, Equatable, Hashable {
    public static let defaultCalibration = TurnaroundSheetCalibration(
        crossCenterXNormalized: 0.5,
        crossCenterYNormalized: 0.5,
        trimMarginPercent: 0.04,
        normalizeHeightAndBaseline: true,
        slotOrder: [.front, .left, .back, .right]
    )

    public var crossCenterXNormalized: Double
    public var crossCenterYNormalized: Double
    public var trimMarginPercent: Double
    public var normalizeHeightAndBaseline: Bool
    public var slotOrder: [OrthoCameraView]

    public init(
        crossCenterXNormalized: Double = 0.5,
        crossCenterYNormalized: Double = 0.5,
        trimMarginPercent: Double = 0.04,
        normalizeHeightAndBaseline: Bool = true,
        slotOrder: [OrthoCameraView] = [.front, .left, .back, .right]
    ) {
        self.crossCenterXNormalized = crossCenterXNormalized.isFinite
            ? min(max(crossCenterXNormalized, 0.0), 1.0)
            : 0.5
        self.crossCenterYNormalized = crossCenterYNormalized.isFinite
            ? min(max(crossCenterYNormalized, 0.0), 1.0)
            : 0.5
        self.trimMarginPercent = trimMarginPercent.isFinite
            ? min(max(trimMarginPercent, 0.0), 0.25)
            : 0.04
        self.normalizeHeightAndBaseline = normalizeHeightAndBaseline
        self.slotOrder = slotOrder
    }

    public var isValidSlotOrder: Bool {
        slotOrder.count == OrthoCameraView.allCases.count
            && Set(slotOrder).count == OrthoCameraView.allCases.count
    }

    /// Mirrors `form3d` Quick Swap L/R control on the 2x2 turnaround grid.
    public mutating func swapLeftAndRight() {
        slotOrder = slotOrder.map { view in
            switch view {
            case .left:
                return .right
            case .right:
                return .left
            case .front, .back:
                return view
            }
        }
    }
}

/// Read-only probe result describing local Phase 2/3 runtime dependencies and defaults.
public struct Worker3DEnvironmentStatus: Sendable, Codable, Equatable, Hashable {
    public let uvPath: String?
    public let isUvAvailable: Bool
    public let cxxCompilerPath: String?
    public let isXcodeCppAvailable: Bool
    public let agyCliPath: String?
    public let isAgyCliAvailable: Bool
    public let isRemoteColabEnabledByDefault: Bool
    public let socketPath: String

    public init(
        uvPath: String?,
        cxxCompilerPath: String?,
        isXcodeCppAvailable: Bool,
        agyCliPath: String?,
        isRemoteColabEnabledByDefault: Bool = false,
        socketPath: String
    ) {
        self.uvPath = uvPath
        self.isUvAvailable = uvPath != nil
        self.cxxCompilerPath = cxxCompilerPath
        self.isXcodeCppAvailable = isXcodeCppAvailable
        self.agyCliPath = agyCliPath
        self.isAgyCliAvailable = agyCliPath != nil
        self.isRemoteColabEnabledByDefault = isRemoteColabEnabledByDefault
        self.socketPath = socketPath
    }
}

/// Request payload dispatched to the local `uv` Python 3D worker over Unix Domain Socket.
public struct Generation3DRequest: Sendable, Codable, Equatable {
    public let projectId: String
    public let engine: Model3DEngineKind
    public let sourceImageURLs: [URL]
    public let prompt: String?
    public let calibration: TurnaroundSheetCalibration?
    public let fromStep: Studio3DStep
    public let toStep: Studio3DStep
    public let targetHeightMm: Double
    public let outputDir: URL

    public init(
        projectId: String,
        engine: Model3DEngineKind,
        sourceImageURLs: [URL],
        prompt: String? = nil,
        calibration: TurnaroundSheetCalibration? = nil,
        fromStep: Studio3DStep = .step1PromptOptimize,
        toStep: Studio3DStep = .step5ReconstructAndPostprocess,
        targetHeightMm: Double = 100.0,
        outputDir: URL
    ) {
        self.projectId = projectId
        self.engine = engine
        self.sourceImageURLs = sourceImageURLs
        self.prompt = prompt
        self.calibration = calibration
        self.fromStep = fromStep
        self.toStep = toStep
        self.targetHeightMm = targetHeightMm
        self.outputDir = outputDir
    }

    public func validate() throws {
        try IDValidator.validateProjectID(projectId)
        guard !sourceImageURLs.isEmpty else {
            throw Seam3DError.emptySourceImages
        }
        guard fromStep.rawValue <= toStep.rawValue else {
            throw Seam3DError.invalidStepRange
        }
        guard targetHeightMm.isFinite, targetHeightMm >= 10.0, targetHeightMm <= 500.0 else {
            throw Seam3DError.invalidTargetHeight
        }
        if let calibration, !calibration.isValidSlotOrder {
            throw Seam3DError.invalidCalibration
        }
    }
}

/// Streaming progress update emitted by the Phase 2 3D worker.
public struct Generation3DProgressEvent: Sendable, Codable, Equatable {
    public let projectId: String
    public let step: Studio3DStep
    public let progressFraction: Double
    public let message: String
    public let outputMeshURL: URL?

    public init(
        projectId: String,
        step: Studio3DStep,
        progressFraction: Double,
        message: String,
        outputMeshURL: URL? = nil
    ) {
        self.projectId = projectId
        self.step = step
        self.progressFraction = progressFraction.isFinite ? min(max(progressFraction, 0.0), 1.0) : 0.0
        self.message = message
        self.outputMeshURL = outputMeshURL
    }
}

/// Seam contract for Phase 2 local `uv` Python 3D generation worker.
public protocol Generation3DWorkerProtocol: Sendable {
    func checkEnvironment() async -> Worker3DEnvironmentStatus
    func runGeneration(request: Generation3DRequest) -> AsyncThrowingStream<Generation3DProgressEvent, Error>
    func terminateIdleWorker() async
}

/// Connector pin geometries for Phase 3 C++20 `Manifold` part splitting.
public enum ConnectorKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case cylindricalPeg
    case squareKey
    case dovetail
}

/// Articulated joint geometries for Phase 3 C++20 `Manifold` figure prep.
public enum JointKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case ballAndSocket
    case snapHinge
}

/// Region scope for boolean mesh splitting in Phase 3.
public enum CutRegion: Sendable, Codable, Equatable {
    case infinitePlane
    case scopedBoundingBox(centerMm: SIMD3<Double>, extentsMm: SIMD3<Double>)
}

/// Request for splitting a 3D mesh and generating print-ready connectors/pins.
public struct PartSplitRequest: Sendable, Codable, Equatable {
    public let sourceMeshURL: URL
    public let planeNormal: SIMD3<Double>
    public let planeOriginMm: SIMD3<Double>
    public let cutRegion: CutRegion
    public let connectorKind: ConnectorKind?
    public let clearanceToleranceMm: Double
    public let exportPinsSeparatelyFlat: Bool

    public init(
        sourceMeshURL: URL,
        planeNormal: SIMD3<Double>,
        planeOriginMm: SIMD3<Double>,
        cutRegion: CutRegion = .infinitePlane,
        connectorKind: ConnectorKind? = .cylindricalPeg,
        clearanceToleranceMm: Double = 0.20,
        exportPinsSeparatelyFlat: Bool = true
    ) {
        self.sourceMeshURL = sourceMeshURL
        self.planeNormal = planeNormal
        self.planeOriginMm = planeOriginMm
        self.cutRegion = cutRegion
        self.connectorKind = connectorKind
        self.clearanceToleranceMm = clearanceToleranceMm
        self.exportPinsSeparatelyFlat = exportPinsSeparatelyFlat
    }
}

/// Request for cutting an articulated joint socket and ball/hinge pair in Phase 3.
public struct JointPrepRequest: Sendable, Codable, Equatable {
    public let sourceMeshURL: URL
    public let jointKind: JointKind
    public let jointCenterMm: SIMD3<Double>
    public let socketAxis: SIMD3<Double>
    public let ballDiameterMm: Double
    public let clearanceToleranceMm: Double

    public init(
        sourceMeshURL: URL,
        jointKind: JointKind,
        jointCenterMm: SIMD3<Double>,
        socketAxis: SIMD3<Double>,
        ballDiameterMm: Double,
        clearanceToleranceMm: Double = 0.20
    ) {
        self.sourceMeshURL = sourceMeshURL
        self.jointKind = jointKind
        self.jointCenterMm = jointCenterMm
        self.socketAxis = socketAxis
        self.ballDiameterMm = ballDiameterMm
        self.clearanceToleranceMm = clearanceToleranceMm
    }
}

/// Result of a Phase 3 C++20 `Manifold` part-splitting or joint-generation operation.
public struct PartSplitResult: Sendable, Codable, Equatable {
    public let exportedPartURLs: [URL]
    public let exportedPinURLs: [URL]
    public let isWatertight: Bool
    public let warningMessage: String?

    public init(
        exportedPartURLs: [URL],
        exportedPinURLs: [URL] = [],
        isWatertight: Bool,
        warningMessage: String? = nil
    ) {
        self.exportedPartURLs = exportedPartURLs
        self.exportedPinURLs = exportedPinURLs
        self.isWatertight = isWatertight
        self.warningMessage = warningMessage
    }
}

/// Seam contract for Phase 3 C++20 `Manifold` print-prep geometry operations.
public protocol MeshPrintPrepProtocol: Sendable {
    func splitMeshAndAddConnectors(_ request: PartSplitRequest, outputDir: URL) async throws -> PartSplitResult
    func generateArticulatedJoint(_ request: JointPrepRequest, outputDir: URL) async throws -> PartSplitResult
}

/// Validation and unimplemented-phase errors for `PrintCraft3DBridge` contracts.
public enum Seam3DError: Error, Sendable, Equatable {
    case invalidProjectID
    case invalidStepRange
    case emptySourceImages
    case invalidTargetHeight
    case invalidCalibration
    case phase2NotImplemented
    case phase3NotImplemented
}
