import Foundation
@testable import PrintCraftCore
import Testing

@Test func vietnameseDefaultAndWhitePaperSurfaceAcrossThemes() throws {
    let prefs = AppPreferences.defaultPreferences
    #expect(prefs.language == .vietnamese)
    #expect(prefs.appearanceMode == .system)
    #expect(AppLanguage.vietnamese.rawValue == "vi")
    #expect(AppLanguage.english.rawValue == "en")

    for mode in AppearanceMode.allCases {
        #expect(CanvasSurfacePolicy.sheetPaperHexColor(for: mode) == "#FFFFFF")
    }

    let packageRoot = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
    let catalogURL = packageRoot.appendingPathComponent("Sources/PrintCraftApp/Resources/Localizable.xcstrings")
    #expect(FileManager.default.fileExists(atPath: catalogURL.path))

    let data = try Data(contentsOf: catalogURL)
    let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    #expect((json["sourceLanguage"] as? String) == "vi")
    #expect((json["version"] as? String) == "1.0")

    let strings = try #require(json["strings"] as? [String: [String: Any]])
    #expect(strings.count >= 60)

    for (key, entry) in strings {
        #expect(!key.isEmpty)
        let localizations = try #require(entry["localizations"] as? [String: [String: Any]])
        let viUnit = try #require(localizations["vi"]?["stringUnit"] as? [String: Any])
        let enUnit = try #require(localizations["en"]?["stringUnit"] as? [String: Any])
        let viValue = try #require(viUnit["value"] as? String)
        let enValue = try #require(enUnit["value"] as? String)
        #expect(!viValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        #expect(!enValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }
}
