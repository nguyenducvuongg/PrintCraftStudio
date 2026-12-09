import Foundation
import PrintCraftCore

/// Supported image-generation and turnaround style presets for Phase 2 Gemini Creative Studio.
public enum PrintStylePreset: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case chibiVinylToy = "chibi_vinyl_toy"
    case clayFigurine = "clay_figurine"
    case sculptureBust = "sculpture_bust"
    case turnaround2x2Ortho = "turnaround_2x2_ortho"
    case idPhotoBackdropClean = "id_photo_backdrop_clean"
    case outpaintBleedExtend = "outpaint_bleed_extend"
    case animeWatercolor2D = "anime_watercolor_2d"
    case studioPortraitLighting = "studio_portrait_lighting"

    public var defaultDestination: OrderKind {
        switch self {
        case .chibiVinylToy, .clayFigurine, .sculptureBust, .turnaround2x2Ortho:
            return .model3D
        case .idPhotoBackdropClean, .outpaintBleedExtend, .animeWatercolor2D, .studioPortraitLighting:
            return .photo2D
        }
    }

    public var defaultAspectRatio: String {
        switch self {
        case .turnaround2x2Ortho:
            return "1:1"
        case .idPhotoBackdropClean:
            return "3:4"
        default:
            return "1:1"
        }
    }
}

/// Explicit per-request user opt-in token required before uploading images to cloud Gemini endpoints.
public struct CloudPrivacyConsentToken: Sendable, Codable, Equatable, Hashable {
    public static let defaultMaxAgeSeconds: TimeInterval = 900

    public let grantedAt: Date
    public let scopeDescription: String

    public init(grantedAt: Date = Date(), scopeDescription: String) {
        self.grantedAt = grantedAt
        self.scopeDescription = scopeDescription
    }

    public func validate(
        referenceDate: Date = Date(),
        maxAgeSeconds: TimeInterval = defaultMaxAgeSeconds
    ) throws {
        let trimmedScope = scopeDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedScope.isEmpty else {
            throw GeminiCreativeSeamError.invalidPrivacyConsent
        }
        guard maxAgeSeconds > 0 else {
            throw GeminiCreativeSeamError.invalidPrivacyConsent
        }
        let age = referenceDate.timeIntervalSince(grantedAt)
        guard age >= -5.0, age <= maxAgeSeconds else {
            throw GeminiCreativeSeamError.invalidPrivacyConsent
        }
    }
}

/// Request payload for Gemini Creative image generation or turnaround sheet transformation.
public struct CreativeImageRequest: Sendable, Codable, Equatable, Hashable {
    public let sourceImageURL: URL?
    public let prompt: String
    public let stylePreset: PrintStylePreset
    public let targetAspectRatio: String
    public let targetDestination: OrderKind
    public let consentToken: CloudPrivacyConsentToken

    public init(
        sourceImageURL: URL?,
        prompt: String,
        stylePreset: PrintStylePreset,
        targetAspectRatio: String,
        targetDestination: OrderKind,
        consentToken: CloudPrivacyConsentToken
    ) {
        self.sourceImageURL = sourceImageURL
        self.prompt = prompt
        self.stylePreset = stylePreset
        self.targetAspectRatio = targetAspectRatio
        self.targetDestination = targetDestination
        self.consentToken = consentToken
    }

    public func validateForUpload(
        mode: GeminiConnectorMode,
        referenceDate: Date = Date()
    ) throws {
        guard mode != .disabled else {
            throw GeminiCreativeSeamError.connectorDisabled
        }
        try consentToken.validate(referenceDate: referenceDate)
        guard !prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw GeminiCreativeSeamError.emptyPrompt
        }
        guard !targetAspectRatio.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw GeminiCreativeSeamError.invalidAspectRatio
        }
    }
}

/// Current configuration status of the Gemini Creative connector (zero cookie scraping).
public struct GeminiConnectorStatus: Sendable, Codable, Equatable, Hashable {
    public let mode: GeminiConnectorMode
    public let isConfigured: Bool
    public let agyBinaryPath: String?
    public let hasKeychainApiKey: Bool
    public let keychainService: String
    public let statusMessage: String

    public init(
        mode: GeminiConnectorMode,
        isConfigured: Bool,
        agyBinaryPath: String?,
        hasKeychainApiKey: Bool,
        keychainService: String = AppPreferences.geminiKeychainService,
        statusMessage: String = ""
    ) {
        self.mode = mode
        self.isConfigured = isConfigured
        self.agyBinaryPath = agyBinaryPath
        self.hasKeychainApiKey = hasKeychainApiKey
        self.keychainService = keychainService
        self.statusMessage = statusMessage
    }
}

/// Output artifact metadata from a Phase 2 Gemini Creative generation call.
public struct CreativeImageResult: Sendable, Codable, Equatable, Hashable {
    public let outputURL: URL
    public let connectorMode: GeminiConnectorMode
    public let stylePreset: PrintStylePreset
    public let pixelWidth: Int
    public let pixelHeight: Int
    public let generatedAt: Date

    public init(
        outputURL: URL,
        connectorMode: GeminiConnectorMode,
        stylePreset: PrintStylePreset,
        pixelWidth: Int,
        pixelHeight: Int,
        generatedAt: Date = Date()
    ) {
        self.outputURL = outputURL
        self.connectorMode = connectorMode
        self.stylePreset = stylePreset
        self.pixelWidth = max(0, pixelWidth)
        self.pixelHeight = max(0, pixelHeight)
        self.generatedAt = generatedAt
    }
}

/// Errors emitted by Gemini Creative privacy validation or Phase 2 connector stubs.
public enum GeminiCreativeSeamError: Error, Sendable, Equatable {
    case connectorDisabled
    case invalidPrivacyConsent
    case emptyPrompt
    case invalidAspectRatio
    case missingConfirmedAgyBinary
    case missingKeychainApiKey
    case phase2NotImplemented
}

/// Security policy helpers enforcing NSOpenPanel-confirmed `agy` paths and Keychain-only API keys.
public enum GeminiConnectorPolicy: Sendable {
    public static let keychainService = AppPreferences.geminiKeychainService

    public static func isValidConfirmedAgyBinaryPath(_ path: String?) -> Bool {
        guard let rawPath = path?.trimmingCharacters(in: .whitespacesAndNewlines),
              !rawPath.isEmpty,
              rawPath.hasPrefix("/") else {
            return false
        }
        let forbiddenChars = CharacterSet(charactersIn: "\0\n\r;|&$`\\\"'")
        guard rawPath.rangeOfCharacter(from: forbiddenChars) == nil else {
            return false
        }
        let url = URL(fileURLWithPath: rawPath).standardizedFileURL
        guard url.lastPathComponent == "agy" else {
            return false
        }
        return FileManager.default.isExecutableFile(atPath: url.path)
    }
}

/// Seam contract for Phase 2 Gemini Creative Studio (`agy` CLI delegation or Keychain API key).
public protocol GeminiCreativeStudioProtocol: Sendable {
    func currentConnectorStatus() async -> GeminiConnectorStatus
    func generateOrTransformImage(_ request: CreativeImageRequest, outputURL: URL) async throws -> CreativeImageResult
}
