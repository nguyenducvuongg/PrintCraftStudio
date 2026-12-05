import Foundation
import PrintCraftCore

/// Errors thrown when layout configuration or item dimensions cannot fit.
public enum LayoutError: Error, Sendable, Equatable, LocalizedError {
    case itemExceedsPrintableArea(itemId: String)
    case invalidPaperDimensions(paperSize: PaperSize, widthMm: Double?, heightMm: Double?)
    case invalidConfiguration(reason: String)

    public var errorDescription: String? {
        switch self {
        case .itemExceedsPrintableArea(let itemId):
            return "Photo item '\(itemId)' exceeds printable sheet area after margins."
        case .invalidPaperDimensions(let paperSize, let widthMm, let heightMm):
            return "Invalid paper dimensions for \(paperSize.rawValue): \(widthMm ?? -1)x\(heightMm ?? -1) mm."
        case .invalidConfiguration(let reason):
            return "Invalid layout configuration: \(reason)"
        }
    }
}

/// Non-fatal advisory warnings emitted by layout solvers.
public struct LayoutWarning: Sendable, Codable, Equatable, Hashable {
    public enum Code: String, Sendable, Codable, Equatable, Hashable {
        case borderlessPrinterRequired
        case marginTooNarrowForCutLabels
        case itemSkipped
    }

    public let code: Code
    public let sheetIndex: Int?
    public let itemId: String?
    public let message: String

    public init(
        code: Code,
        sheetIndex: Int? = nil,
        itemId: String? = nil,
        message: String
    ) {
        self.code = code
        self.sheetIndex = sheetIndex
        self.itemId = itemId
        self.message = message
    }
}

/// Empty-slot gift candidate proposed on the trailing sheet when enabled.
public struct EmptySlotSuggestion: Sendable, Codable, Equatable, Hashable, Identifiable {
    public let id: String
    public let sheetIndex: Int
    public let candidateFrameMm: RectMm
    public let suggestedTemplateId: String?
    public let message: String

    public init(
        id: String,
        sheetIndex: Int,
        candidateFrameMm: RectMm,
        suggestedTemplateId: String? = nil,
        message: String
    ) {
        self.id = id
        self.sheetIndex = sheetIndex
        self.candidateFrameMm = candidateFrameMm
        self.suggestedTemplateId = suggestedTemplateId
        self.message = message
    }
}

/// Configuration driving sheet sizing, margins, cut lines, and solver behavior.
public struct LayoutSheetConfiguration: Sendable, Codable, Equatable, Hashable {
    public var paperSize: PaperSize
    public var customPaperDimensionsMm: SizeMm?
    public var layoutMode: LayoutMode
    public var marginMm: EdgeInsetsMm
    public var gapBetweenPhotosMm: Double
    public var bleedMarginMm: Double
    public var hasCutLines: Bool
    public var cutLineStyle: CutLineStyle
    public var cutLineThicknessPt: Double
    public var cutLineContrastMode: CutLineContrastMode
    public var manualCutOptimization: Bool
    public var showMarginCutLabels: Bool
    public var allowRotation: Bool
    public var suggestEmptySlotGifts: Bool

    public init(
        paperSize: PaperSize = .a4,
        customPaperDimensionsMm: SizeMm? = nil,
        layoutMode: LayoutMode = .grid,
        marginMm: EdgeInsetsMm = EdgeInsetsMm(all: 5.0),
        gapBetweenPhotosMm: Double = 3.0,
        bleedMarginMm: Double = 1.5,
        hasCutLines: Bool = true,
        cutLineStyle: CutLineStyle = .marginTicks,
        cutLineThicknessPt: Double = 0.35,
        cutLineContrastMode: CutLineContrastMode = .highContrastDualTone,
        manualCutOptimization: Bool = true,
        showMarginCutLabels: Bool = true,
        allowRotation: Bool = true,
        suggestEmptySlotGifts: Bool = false
    ) {
        self.paperSize = paperSize
        self.customPaperDimensionsMm = customPaperDimensionsMm
        self.layoutMode = layoutMode
        self.marginMm = marginMm
        self.gapBetweenPhotosMm = gapBetweenPhotosMm
        self.bleedMarginMm = bleedMarginMm
        self.hasCutLines = hasCutLines
        self.cutLineStyle = cutLineStyle
        self.cutLineThicknessPt = cutLineThicknessPt
        self.cutLineContrastMode = cutLineContrastMode
        self.manualCutOptimization = manualCutOptimization
        self.showMarginCutLabels = showMarginCutLabels
        self.allowRotation = allowRotation
        self.suggestEmptySlotGifts = suggestEmptySlotGifts
    }

    public init(
        order: PrintOrder,
        allowRotation: Bool = true,
        suggestEmptySlotGifts: Bool = false
    ) {
        let customSize: SizeMm?
        if order.paperSize == .custom,
           let width = order.customPaperWidthMm,
           let height = order.customPaperHeightMm {
            customSize = SizeMm(width: width, height: height)
        } else {
            customSize = nil
        }

        self.init(
            paperSize: order.paperSize,
            customPaperDimensionsMm: customSize,
            layoutMode: order.layoutMode,
            marginMm: EdgeInsetsMm(
                top: order.marginTopMm,
                left: order.marginLeftMm,
                bottom: order.marginBottomMm,
                right: order.marginRightMm
            ),
            gapBetweenPhotosMm: order.gapBetweenPhotosMm,
            bleedMarginMm: order.bleedMarginMm,
            hasCutLines: order.hasCutLines,
            cutLineStyle: order.cutLineStyle,
            cutLineThicknessPt: order.cutLineThicknessPt,
            cutLineContrastMode: order.cutLineContrastMode,
            manualCutOptimization: order.manualCutOptimization,
            showMarginCutLabels: order.showMarginCutLabels,
            allowRotation: allowRotation,
            suggestEmptySlotGifts: suggestEmptySlotGifts
        )
    }

    public static func a4Standard(
        margin: Double = 5.0,
        gap: Double = 3.0,
        bleed: Double = 1.5
    ) -> LayoutSheetConfiguration {
        LayoutSheetConfiguration(
            paperSize: .a4,
            customPaperDimensionsMm: nil,
            layoutMode: .grid,
            marginMm: EdgeInsetsMm(all: margin),
            gapBetweenPhotosMm: gap,
            bleedMarginMm: bleed,
            hasCutLines: true,
            cutLineStyle: .marginTicks,
            cutLineThicknessPt: 0.35,
            cutLineContrastMode: .highContrastDualTone,
            manualCutOptimization: true,
            showMarginCutLabels: true,
            allowRotation: true,
            suggestEmptySlotGifts: false
        )
    }
}

/// Single placed photo slot on a sheet in physical millimeters.
public struct PlacedPhotoSlot: Sendable, Codable, Equatable, Hashable, Identifiable {
    public let id: String
    public let sheetIndex: Int
    public let orderItemId: String
    public let originOrderId: String?
    public let frameMm: RectMm
    public let bleedFrameMm: RectMm
    public let isRotated90: Bool
    public let borderStyle: BorderStyle
    public let cornerRadiusMm: Double
    public let frameStyleId: String?
    public let isPolaroidMini: Bool
    public let isGiftSuggestion: Bool

    public init(
        id: String,
        sheetIndex: Int,
        orderItemId: String,
        originOrderId: String? = nil,
        frameMm: RectMm,
        bleedFrameMm: RectMm,
        isRotated90: Bool = false,
        borderStyle: BorderStyle = .none,
        cornerRadiusMm: Double = 0.0,
        frameStyleId: String? = nil,
        isPolaroidMini: Bool = false,
        isGiftSuggestion: Bool = false
    ) {
        self.id = id
        self.sheetIndex = sheetIndex
        self.orderItemId = orderItemId
        self.originOrderId = originOrderId
        self.frameMm = frameMm
        self.bleedFrameMm = bleedFrameMm
        self.isRotated90 = isRotated90
        self.borderStyle = borderStyle
        self.cornerRadiusMm = cornerRadiusMm
        self.frameStyleId = frameStyleId
        self.isPolaroidMini = isPolaroidMini
        self.isGiftSuggestion = isGiftSuggestion
    }
}

/// Single sheet output containing placed slots and cut-count metrics.
public struct LayoutSheet: Sendable, Codable, Equatable, Hashable, Identifiable {
    public let id: String
    public let sheetIndex: Int
    public let paperDimensionsMm: SizeMm
    public let slots: [PlacedPhotoSlot]
    public let straightCutLineCount: Int

    public init(
        id: String,
        sheetIndex: Int,
        paperDimensionsMm: SizeMm,
        slots: [PlacedPhotoSlot],
        straightCutLineCount: Int
    ) {
        self.id = id
        self.sheetIndex = sheetIndex
        self.paperDimensionsMm = paperDimensionsMm
        self.slots = slots
        self.straightCutLineCount = straightCutLineCount
    }
}

/// Complete layout calculation result produced by any `LayoutSolverProtocol`.
public struct LayoutResult: Sendable, Codable, Equatable, Hashable {
    public let sheets: [LayoutSheet]
    public let totalPlacedPhotos: Int
    public let totalSheetCount: Int
    public let paperUtilizationPercent: Double
    public let paperWastePercent: Double
    public let cutMarksPerSheet: [[CutMarkSegmentMm]]
    public let emptySlotGiftCandidates: [EmptySlotSuggestion]
    public let warnings: [LayoutWarning]

    public init(
        sheets: [LayoutSheet],
        totalPlacedPhotos: Int,
        totalSheetCount: Int,
        paperUtilizationPercent: Double,
        paperWastePercent: Double,
        cutMarksPerSheet: [[CutMarkSegmentMm]],
        emptySlotGiftCandidates: [EmptySlotSuggestion],
        warnings: [LayoutWarning]
    ) {
        self.sheets = sheets
        self.totalPlacedPhotos = totalPlacedPhotos
        self.totalSheetCount = totalSheetCount
        self.paperUtilizationPercent = paperUtilizationPercent
        self.paperWastePercent = paperWastePercent
        self.cutMarksPerSheet = cutMarksPerSheet
        self.emptySlotGiftCandidates = emptySlotGiftCandidates
        self.warnings = warnings
    }
}

/// Contract implemented by all 2D layout packing solvers.
public protocol LayoutSolverProtocol: Sendable {
    func solve(items: [OrderPhotoItem], config: LayoutSheetConfiguration) throws -> LayoutResult
}
