import Foundation
import PrintCraft2DEngine
import PrintCraftCore

/// Runtime VI/EN localization resolver backed by `Bundle.module` `.lproj` tables and `.xcstrings` fallback.
enum AppL10n {
    private static let fallbackCatalog: [String: [String: String]] = loadFallbackCatalog()

    static func locale(for language: AppLanguage) -> Locale {
        Locale(identifier: language.rawValue)
    }

    static func tr(_ key: String, _ language: AppLanguage) -> String {
        if let bundlePath = Bundle.module.path(forResource: language.rawValue, ofType: "lproj"),
           let langBundle = Bundle(path: bundlePath) {
            let value = langBundle.localizedString(forKey: key, value: "__MISSING__", table: "Localizable")
            if value != "__MISSING__" && value != key {
                return value
            }
        }
        if let fallback = fallbackCatalog[key]?[language.rawValue] {
            return fallback
        }
        return key
    }

    static func formatLength(_ mm: Double, unit: MeasurementUnit) -> String {
        if unit == .cm {
            return String(format: "%.2f cm", UnitConverter.mmToCm(mm))
        }
        return String(format: "%.1f mm", mm)
    }

    static func formatDimensions(widthMm: Double, heightMm: Double, unit: MeasurementUnit) -> String {
        if unit == .cm {
            return String(
                format: "%.2f × %.2f cm",
                UnitConverter.mmToCm(widthMm),
                UnitConverter.mmToCm(heightMm)
            )
        }
        return String(format: "%.1f × %.1f mm", widthMm, heightMm)
    }

    static func statusLabel(_ status: OrderStatus, _ language: AppLanguage) -> String {
        switch status {
        case .new:
            return tr("kanban.col.new", language)
        case .inProgress:
            return tr("kanban.col.inProgress", language)
        case .printed:
            return tr("kanban.col.printed", language)
        case .delivered:
            return tr("kanban.col.delivered", language)
        }
    }

    static func layoutModeLabel(_ mode: LayoutMode, _ language: AppLanguage) -> String {
        switch mode {
        case .grid:
            return tr("config.mode.grid", language)
        case .repeat:
            return tr("config.mode.repeat", language)
        case .single:
            return tr("config.mode.single", language)
        case .multiSize:
            return tr("config.mode.multiSize", language)
        case .collage:
            return tr("config.mode.collage", language)
        case .batch:
            return tr("config.mode.batch", language)
        }
    }

    static func cutStyleLabel(_ style: CutLineStyle, _ language: AppLanguage) -> String {
        switch style {
        case .marginTicks:
            return tr("config.cutStyle.marginTicks", language)
        case .fullThroughLines:
            return tr("config.cutStyle.fullThrough", language)
        case .sharedCutLines:
            return tr("config.cutStyle.sharedCut", language)
        case .cornerTicks:
            return tr("config.cutStyle.cornerTicks", language)
        }
    }

    static func borderStyleLabel(_ style: BorderStyle, _ language: AppLanguage) -> String {
        switch style {
        case .thickBase:
            return tr("config.border.thickBase", language)
        case .thin:
            return tr("config.border.thin", language)
        case .none:
            return tr("config.border.none", language)
        }
    }

    static func colorPresetLabel(_ preset: ColorPresetName, _ language: AppLanguage) -> String {
        switch preset {
        case .none:
            return tr("crop.presetNone", language)
        case .auto:
            return tr("crop.autoEnhance", language)
        case .brightSkin:
            return tr("crop.presetBrightSkin", language)
        case .clear:
            return tr("crop.presetClear", language)
        }
    }

    static func paperSizeLabel(_ paper: PaperSize, _ language: AppLanguage) -> String {
        switch paper {
        case .a4:
            return "A4 (210 × 297 mm)"
        case .a5:
            return "A5 (148 × 210 mm)"
        case .p10x15:
            return "10×15 cm (100 × 150 mm)"
        case .custom:
            return language == .vietnamese ? "Khổ tùy biến" : "Custom Size"
        }
    }

    private static func loadFallbackCatalog() -> [String: [String: String]] {
        guard let url = Bundle.module.url(forResource: "Localizable", withExtension: "xcstrings"),
              let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let strings = json["strings"] as? [String: [String: Any]] else {
            return [:]
        }
        var parsed: [String: [String: String]] = [:]
        for (key, entry) in strings {
            guard let localizations = entry["localizations"] as? [String: [String: Any]] else {
                continue
            }
            var map: [String: String] = [:]
            for lang in ["vi", "en"] {
                if let unit = localizations[lang]?["stringUnit"] as? [String: Any],
                   let value = unit["value"] as? String {
                    map[lang] = value
                }
            }
            parsed[key] = map
        }
        return parsed
    }
}
