import Foundation

public struct OrderPhotoItem: Sendable, Codable, Equatable, Hashable, Identifiable {
    public static let blurryDpiThreshold: Double = 200.0

    public let id: String
    public var orderId: String
    public var serviceItemId: String?
    public var sourceOriginOrderId: String?
    public var sourcePathDisplay: String
    public var bookmarkData: Data?
    public var archivedRelPath: String?
    public var sourceKind: PhotoSourceKind
    public var pdfPageIndex: Int?
    public var pixelWidth: Int
    public var pixelHeight: Int
    public var photoWidthMm: Double
    public var photoHeightMm: Double
    public var quantity: Int
    public var cropX: Double
    public var cropY: Double
    public var cropZoom: Double
    public var brightness: Double
    public var contrast: Double
    public var temperature: Double
    public var colorPreset: ColorPresetName
    public var borderStyle: BorderStyle
    public var cornerRadiusMm: Double
    public var enableBleed: Bool
    public var frameStyleId: String?
    public var isPolaroidMini: Bool
    public var isGiftBonusSlot: Bool
    public var calculatedDpi: Double
    public var isBlurryWarning: Bool
    public var aiEnhanced: Bool
    public var aiEnhancementModel: AIEnhancementModelKind
    public var enhancedCacheRelPath: String?
    public var slotOrder: Int

    public init(
        id: String = "item_\(UUID().uuidString.lowercased())",
        orderId: String,
        serviceItemId: String? = nil,
        sourceOriginOrderId: String? = nil,
        sourcePathDisplay: String,
        bookmarkData: Data? = nil,
        archivedRelPath: String? = nil,
        sourceKind: PhotoSourceKind = .image,
        pdfPageIndex: Int? = nil,
        pixelWidth: Int,
        pixelHeight: Int,
        photoWidthMm: Double = 100.0,
        photoHeightMm: Double = 150.0,
        quantity: Int = 1,
        cropX: Double = 0.5,
        cropY: Double = 0.5,
        cropZoom: Double = 1.0,
        brightness: Double = 0.0,
        contrast: Double = 0.0,
        temperature: Double = 0.0,
        colorPreset: ColorPresetName = .none,
        borderStyle: BorderStyle = .none,
        cornerRadiusMm: Double = 0.0,
        enableBleed: Bool = true,
        frameStyleId: String? = nil,
        isPolaroidMini: Bool = false,
        isGiftBonusSlot: Bool = false,
        aiEnhanced: Bool = false,
        aiEnhancementModel: AIEnhancementModelKind = .none,
        enhancedCacheRelPath: String? = nil,
        slotOrder: Int = 0
    ) {
        let clampedPxW = max(1, pixelWidth)
        let clampedPxH = max(1, pixelHeight)
        let clampedWidthMm = photoWidthMm.clampedFinite(to: 5.0...1500.0, fallback: 100.0)
        let clampedHeightMm = photoHeightMm.clampedFinite(to: 5.0...1500.0, fallback: 150.0)
        let clampedZoom = cropZoom.clampedFinite(to: 1.0...10.0, fallback: 1.0)
        let computedDpi = Self.computeEffectiveDpi(
            pixelWidth: clampedPxW,
            pixelHeight: clampedPxH,
            photoWidthMm: clampedWidthMm,
            photoHeightMm: clampedHeightMm,
            cropZoom: clampedZoom
        )

        self.id = id.trimmedBounded(maxLength: 80, fallback: "item_\(UUID().uuidString.lowercased())")
        self.orderId = orderId.trimmedBounded(maxLength: 80)
        self.serviceItemId = serviceItemId.optionalTrimmedBounded(maxLength: 80)
        self.sourceOriginOrderId = sourceOriginOrderId.optionalTrimmedBounded(maxLength: 80)
        self.sourcePathDisplay = sourcePathDisplay.trimmedBounded(maxLength: 512)
        self.bookmarkData = bookmarkData
        self.archivedRelPath = archivedRelPath.optionalTrimmedBounded(maxLength: 512)
        self.sourceKind = sourceKind
        self.pdfPageIndex = sourceKind == .pdfPage ? max(0, pdfPageIndex ?? 0) : nil
        self.pixelWidth = clampedPxW
        self.pixelHeight = clampedPxH
        self.photoWidthMm = clampedWidthMm
        self.photoHeightMm = clampedHeightMm
        self.quantity = quantity.clamped(to: 1...5000)
        self.cropX = cropX.clampedFinite(to: 0.0...1.0, fallback: 0.5)
        self.cropY = cropY.clampedFinite(to: 0.0...1.0, fallback: 0.5)
        self.cropZoom = clampedZoom
        self.brightness = brightness.clampedFinite(to: -100.0...100.0, fallback: 0.0)
        self.contrast = contrast.clampedFinite(to: -100.0...100.0, fallback: 0.0)
        self.temperature = temperature.clampedFinite(to: -100.0...100.0, fallback: 0.0)
        self.colorPreset = colorPreset
        self.borderStyle = borderStyle
        self.cornerRadiusMm = cornerRadiusMm.clampedFinite(to: 0.0...50.0, fallback: 0.0)
        self.enableBleed = enableBleed
        self.frameStyleId = frameStyleId.optionalTrimmedBounded(maxLength: 80)
        self.isPolaroidMini = isPolaroidMini
        self.isGiftBonusSlot = isGiftBonusSlot
        self.calculatedDpi = computedDpi
        self.isBlurryWarning = Self.isBlurry(dpi: computedDpi)
        self.aiEnhanced = aiEnhanced
        self.aiEnhancementModel = aiEnhancementModel
        self.enhancedCacheRelPath = enhancedCacheRelPath.optionalTrimmedBounded(maxLength: 512)
        self.slotOrder = max(0, slotOrder)
    }

    public static func computeEffectiveDpi(
        pixelWidth: Int,
        pixelHeight: Int,
        photoWidthMm: Double,
        photoHeightMm: Double,
        cropZoom: Double = 1.0
    ) -> Double {
        guard pixelWidth > 0,
              pixelHeight > 0,
              photoWidthMm.isFinite, photoWidthMm > 0.0,
              photoHeightMm.isFinite, photoHeightMm > 0.0 else {
            return 0.0
        }
        let clampedZoom = cropZoom.clampedFinite(to: 1.0...10.0, fallback: 1.0)
        let dpiX = Double(pixelWidth) / (photoWidthMm / 25.4)
        let dpiY = Double(pixelHeight) / (photoHeightMm / 25.4)
        // Zooming in (>= 1x) crops a smaller pixel span across the same physical frame, lowering DPI.
        return max(0.0, min(dpiX, dpiY) / clampedZoom)
    }

    public static func isBlurry(dpi: Double) -> Bool {
        !dpi.isFinite || dpi < blurryDpiThreshold
    }
}
