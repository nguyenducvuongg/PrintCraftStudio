import Foundation

public enum AppearanceMode: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case system
    case light
    case dark
}

public enum AppLanguage: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case vietnamese = "vi"
    case english = "en"
}

public enum MeasurementUnit: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case mm
    case cm

    public var millimetersPerUnit: Double {
        self == .cm ? 10.0 : 1.0
    }
}

public enum GeminiConnectorMode: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case disabled
    case agyGoogleOnePro = "agy_google_one_pro"
    case geminiApiKey = "gemini_api_key"
}

public struct AppPreferences: Sendable, Codable, Equatable, Hashable {
    public static let geminiKeychainService = "com.printcraft.studio.gemini"

    public static let defaultPreferences = AppPreferences()

    public var appearanceMode: AppearanceMode
    public var language: AppLanguage
    public var measurementDisplayUnit: MeasurementUnit
    public var respectLowPowerMode: Bool
    public var externalStorageRootBookmark: Data?
    public var geminiConnectorMode: GeminiConnectorMode
    public var confirmedAgyBinaryPath: String?
    public var cloudPrivacyConsentRequired: Bool

    public init(
        appearanceMode: AppearanceMode = .system,
        language: AppLanguage = .vietnamese,
        measurementDisplayUnit: MeasurementUnit = .mm,
        respectLowPowerMode: Bool = true,
        externalStorageRootBookmark: Data? = nil,
        geminiConnectorMode: GeminiConnectorMode = .disabled,
        confirmedAgyBinaryPath: String? = nil,
        cloudPrivacyConsentRequired: Bool = true
    ) {
        self.appearanceMode = appearanceMode
        self.language = language
        self.measurementDisplayUnit = measurementDisplayUnit
        self.respectLowPowerMode = respectLowPowerMode
        self.externalStorageRootBookmark = externalStorageRootBookmark
        self.geminiConnectorMode = geminiConnectorMode
        self.confirmedAgyBinaryPath = confirmedAgyBinaryPath.optionalTrimmedBounded(maxLength: 1024)
        self.cloudPrivacyConsentRequired = cloudPrivacyConsentRequired
    }
}

public enum CanvasSurfacePolicy: Sendable {
    public static func sheetPaperHexColor(for mode: AppearanceMode) -> String {
        "#FFFFFF"
    }
}
