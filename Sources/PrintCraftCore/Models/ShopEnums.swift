import Foundation

public enum OrderKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case photo2D = "photo_2d"
    case model3D = "model_3d"
    case mixed
}

public enum OrderStatus: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case new
    case inProgress = "in_progress"
    case printed
    case delivered
}

public enum PaymentStatus: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case paid
    case unpaid
}

public enum PaperSize: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case a4 = "A4"
    case a5 = "A5"
    case p10x15 = "10x15"
    case custom
}

public enum LayoutMode: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case grid
    case `repeat` = "repeat"
    case single
    case multiSize = "multi_size"
    case collage
    case batch
}

public enum CutLineStyle: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case marginTicks = "margin_ticks"
    case fullThroughLines = "full_through"
    case sharedCutLines = "shared_cut"
    case cornerTicks = "corner_ticks"
}

public enum CutLineContrastMode: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case darkGray = "dark_gray"
    case highContrastDualTone = "high_contrast_dual_tone"
}

public enum PrintTarget: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case exportPdf = "export_pdf"
    case directPrint = "direct_print"
}

public enum StorageMode: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case bookmarkReference = "bookmark_reference"
    case archivedCopy = "archived_copy"
}

public enum PhotoSourceKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case image
    case pdfPage = "pdf_page"
}

public enum ColorPresetName: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case none
    case brightSkin = "bright_skin"
    case clear
    case auto
}

public enum BorderStyle: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case thickBase = "thick_base"
    case thin
    case none
}

public enum AIEnhancementModelKind: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case none
    case realEsrgan = "real_esrgan"
    case faceRestore = "face_restore"
    case seedVR23BInt8 = "seedvr2_3b_int8"
    case seedVR23BFp16 = "seedvr2_3b_fp16"
    case seedVR27BQ4 = "seedvr2_7b_q4"
}

public enum PricingUnit: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case perPhoto = "per_photo"
    case perSet = "per_set"
    case perHeightMm = "per_height_mm"
    case perVolumeCm3 = "per_volume_cm3"
}

public enum PrintColorSpace: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case srgb
    case cmyk
}

public enum TemplateCategory: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case seasonal
    case photobooth
    case polaroid
    case identityCard = "identity_card"
    case general
}

public enum SeasonType: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case christmas
    case tet
    case teachersDay = "teachers_day"
    case summer
}

public enum AIModelCategory: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case upscale2D = "upscale_2d"
    case bgRemove = "bg_remove"
    case gen3D = "gen_3d"
}

public enum AIModelRuntime: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case coreml
    case mlxSwift = "mlx_swift"
    case pythonMlx = "python_mlx"
    case pythonMps = "python_mps"
    case remoteColab = "remote_colab"
}

public enum AIModelInstallStatus: String, Sendable, Codable, CaseIterable, Equatable, Hashable {
    case notInstalled = "not_installed"
    case downloading
    case verifying
    case ready
    case corrupted
    case phase2Planned = "phase2_planned"
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

extension Double {
    func clampedFinite(to range: ClosedRange<Double>, fallback: Double) -> Double {
        guard isFinite else { return fallback.clamped(to: range) }
        return clamped(to: range)
    }
}

extension String {
    func trimmedBounded(maxLength: Int, fallback: String = "") -> String {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return fallback }
        return String(trimmed.prefix(maxLength))
    }

    func normalizedPhone(maxLength: Int = 24) -> String {
        let compact = trimmingCharacters(in: .whitespacesAndNewlines).filter { !$0.isWhitespace }
        return String(compact.prefix(maxLength))
    }
}

extension Optional where Wrapped == String {
    func optionalTrimmedBounded(maxLength: Int) -> String? {
        guard let value = self else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return String(trimmed.prefix(maxLength))
    }
}
