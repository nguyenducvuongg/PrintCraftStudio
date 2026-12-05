import Foundation

public struct ServiceItem: Sendable, Codable, Equatable, Hashable, Identifiable {
    public let id: String
    public var name: String
    public var applicableKind: OrderKind
    public var pricingUnit: PricingUnit
    public var unitPriceVnd: Int64
    public var tieredPriceThreshold: Int?
    public var tieredUnitPriceVnd: Int64?
    public var defaultPhotoWidthMm: Double
    public var defaultPhotoHeightMm: Double
    public var defaultPaperSize: PaperSize
    public var defaultQuantityPerSet: Int?
    public var isAddon: Bool

    public init(
        id: String = "svc_\(UUID().uuidString.lowercased())",
        name: String,
        applicableKind: OrderKind = .photo2D,
        pricingUnit: PricingUnit = .perPhoto,
        unitPriceVnd: Int64,
        tieredPriceThreshold: Int? = nil,
        tieredUnitPriceVnd: Int64? = nil,
        defaultPhotoWidthMm: Double = 100.0,
        defaultPhotoHeightMm: Double = 150.0,
        defaultPaperSize: PaperSize = .a4,
        defaultQuantityPerSet: Int? = nil,
        isAddon: Bool = false
    ) {
        let normalizedUnitPrice = max(0, unitPriceVnd)
        let normalizedThreshold = tieredPriceThreshold.map { max(2, $0) }
        let normalizedTieredPrice: Int64? = normalizedThreshold == nil
            ? nil
            : max(0, tieredUnitPriceVnd ?? normalizedUnitPrice)

        self.id = id.trimmedBounded(maxLength: 80, fallback: "svc_\(UUID().uuidString.lowercased())")
        self.name = name.trimmedBounded(maxLength: 100)
        self.applicableKind = applicableKind
        self.pricingUnit = pricingUnit
        self.unitPriceVnd = normalizedUnitPrice
        self.tieredPriceThreshold = normalizedThreshold
        self.tieredUnitPriceVnd = normalizedTieredPrice
        self.defaultPhotoWidthMm = defaultPhotoWidthMm.clampedFinite(to: 5.0...1500.0, fallback: 100.0)
        self.defaultPhotoHeightMm = defaultPhotoHeightMm.clampedFinite(to: 5.0...1500.0, fallback: 150.0)
        self.defaultPaperSize = defaultPaperSize
        self.defaultQuantityPerSet = defaultQuantityPerSet.map { max(1, $0) }
        self.isAddon = isAddon
    }
}

public struct OrderAddonItem: Sendable, Codable, Equatable, Hashable, Identifiable {
    public let id: String
    public var orderId: String
    public var serviceItemId: String
    public var quantity: Int
    public var appliedUnitPriceVnd: Int64
    public var lineTotalVnd: Int64

    public init(
        id: String = "addon_\(UUID().uuidString.lowercased())",
        orderId: String,
        serviceItemId: String,
        quantity: Int = 1,
        appliedUnitPriceVnd: Int64
    ) {
        let normalizedQty = max(1, quantity)
        let normalizedPrice = max(0, appliedUnitPriceVnd)

        self.id = id.trimmedBounded(maxLength: 80, fallback: "addon_\(UUID().uuidString.lowercased())")
        self.orderId = orderId.trimmedBounded(maxLength: 80)
        self.serviceItemId = serviceItemId.trimmedBounded(maxLength: 80)
        self.quantity = normalizedQty
        self.appliedUnitPriceVnd = normalizedPrice
        self.lineTotalVnd = Int64(normalizedQty) * normalizedPrice
    }
}

public struct PrintPreset: Sendable, Codable, Equatable, Hashable, Identifiable {
    public let id: String
    public var presetName: String
    public var paperSize: PaperSize
    public var customPaperWidthMm: Double?
    public var customPaperHeightMm: Double?
    public var photoWidthMm: Double
    public var photoHeightMm: Double
    public var gapBetweenPhotosMm: Double
    public var marginTopMm: Double
    public var marginBottomMm: Double
    public var marginLeftMm: Double
    public var marginRightMm: Double
    public var bleedMarginMm: Double
    public var borderType: BorderStyle
    public var cornerRadiusMm: Double
    public var hasCutLines: Bool
    public var cutLineStyle: CutLineStyle
    public var cutLineThicknessPt: Double
    public var cutLineContrastMode: CutLineContrastMode
    public var manualCutOptimization: Bool
    public var showMarginCutLabels: Bool

    public init(
        id: String = "preset_\(UUID().uuidString.lowercased())",
        presetName: String,
        paperSize: PaperSize = .a4,
        customPaperWidthMm: Double? = nil,
        customPaperHeightMm: Double? = nil,
        photoWidthMm: Double = 60.0,
        photoHeightMm: Double = 90.0,
        gapBetweenPhotosMm: Double = 3.0,
        marginTopMm: Double = 5.0,
        marginBottomMm: Double = 5.0,
        marginLeftMm: Double = 5.0,
        marginRightMm: Double = 5.0,
        bleedMarginMm: Double = 1.5,
        borderType: BorderStyle = .none,
        cornerRadiusMm: Double = 0.0,
        hasCutLines: Bool = true,
        cutLineStyle: CutLineStyle = .marginTicks,
        cutLineThicknessPt: Double = 0.35,
        cutLineContrastMode: CutLineContrastMode = .highContrastDualTone,
        manualCutOptimization: Bool = true,
        showMarginCutLabels: Bool = true
    ) {
        self.id = id.trimmedBounded(maxLength: 80, fallback: "preset_\(UUID().uuidString.lowercased())")
        self.presetName = presetName.trimmedBounded(maxLength: 100)
        self.paperSize = paperSize
        if paperSize == .custom {
            self.customPaperWidthMm = customPaperWidthMm.map { $0.clampedFinite(to: 10.0...1500.0, fallback: 210.0) }
            self.customPaperHeightMm = customPaperHeightMm.map { $0.clampedFinite(to: 10.0...1500.0, fallback: 297.0) }
        } else {
            self.customPaperWidthMm = nil
            self.customPaperHeightMm = nil
        }
        self.photoWidthMm = photoWidthMm.clampedFinite(to: 5.0...1500.0, fallback: 60.0)
        self.photoHeightMm = photoHeightMm.clampedFinite(to: 5.0...1500.0, fallback: 90.0)
        self.gapBetweenPhotosMm = gapBetweenPhotosMm.clampedFinite(to: 0.0...50.0, fallback: 3.0)
        self.marginTopMm = marginTopMm.clampedFinite(to: 0.0...100.0, fallback: 5.0)
        self.marginBottomMm = marginBottomMm.clampedFinite(to: 0.0...100.0, fallback: 5.0)
        self.marginLeftMm = marginLeftMm.clampedFinite(to: 0.0...100.0, fallback: 5.0)
        self.marginRightMm = marginRightMm.clampedFinite(to: 0.0...100.0, fallback: 5.0)
        self.bleedMarginMm = bleedMarginMm.clampedFinite(to: 0.0...20.0, fallback: 1.5)
        self.borderType = borderType
        self.cornerRadiusMm = cornerRadiusMm.clampedFinite(to: 0.0...50.0, fallback: 0.0)
        self.hasCutLines = hasCutLines
        self.cutLineStyle = cutLineStyle
        self.cutLineThicknessPt = cutLineThicknessPt.clampedFinite(to: 0.25...1.0, fallback: 0.35)
        self.cutLineContrastMode = cutLineContrastMode
        self.manualCutOptimization = manualCutOptimization
        self.showMarginCutLabels = showMarginCutLabels
    }
}

public struct CalibrationShiftMm: Sendable, Codable, Equatable, Hashable {
    public let dxMm: Double
    public let dyMm: Double

    public init(dxMm: Double, dyMm: Double) {
        self.dxMm = dxMm
        self.dyMm = dyMm
    }
}

public struct PrinterConfiguration: Sendable, Codable, Equatable, Hashable, Identifiable {
    public static let allowedResolutionsDpi: Set<Int> = [300, 600, 1200]

    public let id: String
    public var printerName: String
    public var driverName: String
    public var iccProfileRelPath: String?
    public var outputColorSpace: PrintColorSpace
    public var offsetTopMm: Double
    public var offsetBottomMm: Double
    public var offsetLeftMm: Double
    public var offsetRightMm: Double
    public var defaultResolutionDpi: Int
    public var supportedPaperSizes: [PaperSize]

    public init(
        id: String = "printer_\(UUID().uuidString.lowercased())",
        printerName: String,
        driverName: String,
        iccProfileRelPath: String? = nil,
        outputColorSpace: PrintColorSpace = .srgb,
        offsetTopMm: Double = 0.0,
        offsetBottomMm: Double = 0.0,
        offsetLeftMm: Double = 0.0,
        offsetRightMm: Double = 0.0,
        defaultResolutionDpi: Int = 300,
        supportedPaperSizes: [PaperSize] = [.a4, .a5, .p10x15]
    ) {
        self.id = id.trimmedBounded(maxLength: 80, fallback: "printer_\(UUID().uuidString.lowercased())")
        self.printerName = printerName.trimmedBounded(maxLength: 120)
        self.driverName = driverName.trimmedBounded(maxLength: 120)
        self.iccProfileRelPath = iccProfileRelPath.optionalTrimmedBounded(maxLength: 512)
        self.outputColorSpace = outputColorSpace
        self.offsetTopMm = offsetTopMm.clampedFinite(to: -25.0...25.0, fallback: 0.0)
        self.offsetBottomMm = offsetBottomMm.clampedFinite(to: -25.0...25.0, fallback: 0.0)
        self.offsetLeftMm = offsetLeftMm.clampedFinite(to: -25.0...25.0, fallback: 0.0)
        self.offsetRightMm = offsetRightMm.clampedFinite(to: -25.0...25.0, fallback: 0.0)
        self.defaultResolutionDpi = Self.allowedResolutionsDpi.contains(defaultResolutionDpi)
            ? defaultResolutionDpi
            : 300
        self.supportedPaperSizes = supportedPaperSizes
    }

    public func rigidCenteringShiftMm() -> CalibrationShiftMm {
        CalibrationShiftMm(
            dxMm: (offsetRightMm - offsetLeftMm) / 2.0,
            dyMm: (offsetTopMm - offsetBottomMm) / 2.0
        )
    }
}

public struct PrintTemplate: Sendable, Codable, Equatable, Hashable, Identifiable {
    public let id: String
    public var templateName: String
    public var category: TemplateCategory
    public var seasonType: SeasonType?
    public var previewThumbnailRelPath: String
    public var paperSize: PaperSize
    public var layoutMode: LayoutMode
    public var defaultBorder: BorderStyle
    public var defaultCornerRadiusMm: Double
    public var frameOverlayRelPath: String?
    public var isBuiltIn: Bool

    public init(
        id: String = "tpl_\(UUID().uuidString.lowercased())",
        templateName: String,
        category: TemplateCategory = .seasonal,
        seasonType: SeasonType? = nil,
        previewThumbnailRelPath: String,
        paperSize: PaperSize = .a4,
        layoutMode: LayoutMode = .grid,
        defaultBorder: BorderStyle = .none,
        defaultCornerRadiusMm: Double = 0.0,
        frameOverlayRelPath: String? = nil,
        isBuiltIn: Bool = true
    ) {
        self.id = id.trimmedBounded(maxLength: 80, fallback: "tpl_\(UUID().uuidString.lowercased())")
        self.templateName = templateName.trimmedBounded(maxLength: 120)
        self.category = category
        self.seasonType = seasonType
        self.previewThumbnailRelPath = previewThumbnailRelPath.trimmedBounded(maxLength: 512)
        self.paperSize = paperSize
        self.layoutMode = layoutMode
        self.defaultBorder = defaultBorder
        self.defaultCornerRadiusMm = defaultCornerRadiusMm.clampedFinite(to: 0.0...50.0, fallback: 0.0)
        self.frameOverlayRelPath = frameOverlayRelPath.optionalTrimmedBounded(maxLength: 512)
        self.isBuiltIn = isBuiltIn
    }
}
