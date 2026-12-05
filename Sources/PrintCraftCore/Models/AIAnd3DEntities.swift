import Foundation

public struct InstalledAIModel: Sendable, Codable, Equatable, Hashable, Identifiable {
    public let modelId: String
    public var displayName: String
    public var category: AIModelCategory
    public var runtime: AIModelRuntime
    public var downloadSourceUrl: String?
    public var expectedSha256: String?
    public var estimatedDownloadMb: Int
    public var estimatedPeakRamGb: Double
    public var requiresVaeTiling: Bool
    public var localRelPath: String?
    public var status: AIModelInstallStatus

    public var id: String { modelId }

    public init(
        modelId: String,
        displayName: String,
        category: AIModelCategory = .upscale2D,
        runtime: AIModelRuntime = .mlxSwift,
        downloadSourceUrl: String? = nil,
        expectedSha256: String? = nil,
        estimatedDownloadMb: Int = 0,
        estimatedPeakRamGb: Double = 0.0,
        requiresVaeTiling: Bool = false,
        localRelPath: String? = nil,
        status: AIModelInstallStatus = .notInstalled
    ) {
        self.modelId = modelId.trimmedBounded(maxLength: 120)
        self.displayName = displayName.trimmedBounded(maxLength: 120)
        self.category = category
        self.runtime = runtime
        self.downloadSourceUrl = downloadSourceUrl.optionalTrimmedBounded(maxLength: 512)
        self.expectedSha256 = expectedSha256.optionalTrimmedBounded(maxLength: 64)?.lowercased()
        self.estimatedDownloadMb = max(0, estimatedDownloadMb)
        self.estimatedPeakRamGb = estimatedPeakRamGb.isFinite ? max(0.0, estimatedPeakRamGb) : 0.0
        self.requiresVaeTiling = requiresVaeTiling
        self.localRelPath = localRelPath.optionalTrimmedBounded(maxLength: 512)
        self.status = status
    }
}

public struct Order3DMetadata: Sendable, Codable, Equatable, Hashable, Identifiable {
    public let orderId: String
    public var projectRefId: String
    public var modelEngineId: String?
    public var targetHeightMm: Double?
    public var estimatedVolumeCm3: Double?
    public var partCount: Int
    public var connectorToleranceMm: Double?
    public var manifestRelPath: String?

    public var id: String { orderId }

    public init(
        orderId: String,
        projectRefId: String,
        modelEngineId: String? = nil,
        targetHeightMm: Double? = nil,
        estimatedVolumeCm3: Double? = nil,
        partCount: Int = 1,
        connectorToleranceMm: Double? = nil,
        manifestRelPath: String? = nil
    ) {
        self.orderId = orderId.trimmedBounded(maxLength: 80)
        self.projectRefId = projectRefId.trimmedBounded(maxLength: 32)
        self.modelEngineId = modelEngineId.optionalTrimmedBounded(maxLength: 120)
        self.targetHeightMm = targetHeightMm.map { $0.clampedFinite(to: 10.0...500.0, fallback: 100.0) }
        self.estimatedVolumeCm3 = estimatedVolumeCm3.map { $0.isFinite ? max(0.0, $0) : 0.0 }
        self.partCount = max(1, partCount)
        self.connectorToleranceMm = connectorToleranceMm.map { $0.clampedFinite(to: 0.05...1.0, fallback: 0.2) }
        self.manifestRelPath = manifestRelPath.optionalTrimmedBounded(maxLength: 512)
    }
}
