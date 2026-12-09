import Foundation
import PrintCraftCore

/// Result of evaluating image print density and blur risk against a physical print size.
public struct DpiCheckResult: Sendable, Codable, Equatable, Hashable {
    public let effectiveDpi: Double
    public let isBlurryWarning: Bool
    public let recommendedMaxPrintSizeMm: SizeMm
    public let suggestions: [String]

    public init(
        effectiveDpi: Double,
        isBlurryWarning: Bool,
        recommendedMaxPrintSizeMm: SizeMm,
        suggestions: [String]
    ) {
        self.effectiveDpi = effectiveDpi
        self.isBlurryWarning = isBlurryWarning
        self.recommendedMaxPrintSizeMm = recommendedMaxPrintSizeMm
        self.suggestions = suggestions
    }
}

/// Computes effective print DPI with crop-zoom attenuation and blur warnings (`< 200 DPI`).
public enum DpiAnalyzer: Sendable {
    public static let blurryThresholdDpi: Double = OrderPhotoItem.blurryDpiThreshold
    private static let mmPerInch: Double = 25.4

    /// Evaluates print DPI using Ruling 7: `min(pxW/(wMm/25.4), pxH/(hMm/25.4)) / max(1.0, cropZoom)`.
    public static func compute(
        pixelWidth: Int,
        pixelHeight: Int,
        targetMm: SizeMm,
        cropZoom: Double = 1.0
    ) -> DpiCheckResult {
        guard pixelWidth > 0,
              pixelHeight > 0,
              targetMm.width.isFinite, targetMm.width > 0.0,
              targetMm.height.isFinite, targetMm.height > 0.0 else {
            return DpiCheckResult(
                effectiveDpi: 0.0,
                isBlurryWarning: true,
                recommendedMaxPrintSizeMm: SizeMm(width: 0.0, height: 0.0),
                suggestions: ["Source pixel dimensions or target print size are invalid."]
            )
        }

        let safeZoom = cropZoom.isFinite ? max(1.0, cropZoom) : 1.0
        let dpiX = Double(pixelWidth) / (targetMm.width / mmPerInch)
        let dpiY = Double(pixelHeight) / (targetMm.height / mmPerInch)
        let effectiveDpi = max(0.0, min(dpiX, dpiY) / safeZoom)
        let isBlurry = !effectiveDpi.isFinite || effectiveDpi < blurryThresholdDpi

        let maxWidthMm = ((Double(pixelWidth) / safeZoom) / blurryThresholdDpi) * mmPerInch
        let maxHeightMm = ((Double(pixelHeight) / safeZoom) / blurryThresholdDpi) * mmPerInch
        let maxSize = SizeMm(width: maxWidthMm, height: maxHeightMm)

        let suggestions = buildSuggestions(
            isBlurry: isBlurry,
            effectiveDpi: effectiveDpi,
            maxSizeMm: maxSize,
            cropZoom: safeZoom
        )
        return DpiCheckResult(
            effectiveDpi: effectiveDpi,
            isBlurryWarning: isBlurry,
            recommendedMaxPrintSizeMm: maxSize,
            suggestions: suggestions
        )
    }

    /// Convenience helper evaluating an existing `OrderPhotoItem`.
    public static func compute(for item: OrderPhotoItem) -> DpiCheckResult {
        compute(
            pixelWidth: item.pixelWidth,
            pixelHeight: item.pixelHeight,
            targetMm: SizeMm(width: item.photoWidthMm, height: item.photoHeightMm),
            cropZoom: item.cropZoom
        )
    }

    private static func buildSuggestions(
        isBlurry: Bool,
        effectiveDpi: Double,
        maxSizeMm: SizeMm,
        cropZoom: Double
    ) -> [String] {
        guard isBlurry else { return [] }
        var notes: [String] = [
            "Effective DPI (\(Int(effectiveDpi.rounded())) DPI) is below 200 DPI; "
                + "reduce print size to <= \(Int(maxSizeMm.width.rounded(.down)))"
                + "x\(Int(maxSizeMm.height.rounded(.down))) mm."
        ]
        if cropZoom > 1.0 {
            let formattedZoom = String(format: "%.1f", cropZoom)
            notes.append("Reduce crop zoom (currently \(formattedZoom)x) to preserve source pixel density.")
        }
        notes.append("Run AI Upscale (Real-ESRGAN or SeedVR2) before printing.")
        return notes
    }
}
