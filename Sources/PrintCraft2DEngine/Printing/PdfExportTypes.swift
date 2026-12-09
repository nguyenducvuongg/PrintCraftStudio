import Foundation
import PrintCraftCore

/// Streaming progress reported once per completed PDF page.
public struct PdfExportProgress: Sendable, Codable, Equatable, Hashable {
    public let completedSheets: Int
    public let totalSheets: Int
    public let completedPhotos: Int
    public let totalPhotos: Int
    public let fractionCompleted: Double
    public let currentSheetIndex: Int

    public init(
        completedSheets: Int,
        totalSheets: Int,
        completedPhotos: Int,
        totalPhotos: Int,
        fractionCompleted: Double,
        currentSheetIndex: Int
    ) {
        self.completedSheets = completedSheets
        self.totalSheets = totalSheets
        self.completedPhotos = completedPhotos
        self.totalPhotos = totalPhotos
        self.fractionCompleted = fractionCompleted
        self.currentSheetIndex = currentSheetIndex
    }
}

/// Non-fatal advisory warning emitted during PDF export.
public struct PdfExportWarning: Sendable, Codable, Equatable, Hashable {
    public enum Code: String, Sendable, Codable, Equatable, Hashable {
        case missingSourceURL
        case invalidIccProfileFallbackToGenericCmyk
        case anisotropicFeedDrift
        case marginTooNarrowForCutLabels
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

/// Summary returned upon completing streaming 300 DPI PDF export.
public struct PdfExportSummary: Sendable, Codable, Equatable, Hashable {
    public let outputPdfURL: URL
    public let pageCount: Int
    public let renderedSlotCount: Int
    public let appliedShiftMm: CalibrationShiftMm
    public let outputColorSpace: PrintColorSpace
    public let targetDpi: Int
    public let marginLabelsOverlapAnyPhotoSlot: Bool
    public let calibrationWarnings: [CalibrationWarning]
    public let warnings: [PdfExportWarning]

    public init(
        outputPdfURL: URL,
        pageCount: Int,
        renderedSlotCount: Int,
        appliedShiftMm: CalibrationShiftMm,
        outputColorSpace: PrintColorSpace,
        targetDpi: Int,
        marginLabelsOverlapAnyPhotoSlot: Bool,
        calibrationWarnings: [CalibrationWarning],
        warnings: [PdfExportWarning]
    ) {
        self.outputPdfURL = outputPdfURL
        self.pageCount = pageCount
        self.renderedSlotCount = renderedSlotCount
        self.appliedShiftMm = appliedShiftMm
        self.outputColorSpace = outputColorSpace
        self.targetDpi = targetDpi
        self.marginLabelsOverlapAnyPhotoSlot = marginLabelsOverlapAnyPhotoSlot
        self.calibrationWarnings = calibrationWarnings
        self.warnings = warnings
    }
}

/// Rendering configuration controlling cut-line styling, margin labels, and ICC profile lookup.
public struct PdfRenderOptions: Sendable, Equatable, Hashable {
    public var cutLineThicknessPt: Double
    public var cutLineContrastMode: CutLineContrastMode
    public var showMarginCutLabels: Bool
    public var orderLabel: String?
    public var iccProfilesDirectory: URL?
    public var cmykProfileURLOverride: URL?

    public init(
        cutLineThicknessPt: Double = 0.35,
        cutLineContrastMode: CutLineContrastMode = .highContrastDualTone,
        showMarginCutLabels: Bool = true,
        orderLabel: String? = nil,
        iccProfilesDirectory: URL? = nil,
        cmykProfileURLOverride: URL? = nil
    ) {
        self.cutLineThicknessPt = min(1.0, max(0.25, cutLineThicknessPt))
        self.cutLineContrastMode = cutLineContrastMode
        self.showMarginCutLabels = showMarginCutLabels
        self.orderLabel = orderLabel
        self.iccProfilesDirectory = iccProfilesDirectory
        self.cmykProfileURLOverride = cmykProfileURLOverride
    }

    public init(
        config: LayoutSheetConfiguration,
        orderLabel: String? = nil,
        iccProfilesDirectory: URL? = nil,
        cmykProfileURLOverride: URL? = nil
    ) {
        self.init(
            cutLineThicknessPt: config.cutLineThicknessPt,
            cutLineContrastMode: config.cutLineContrastMode,
            showMarginCutLabels: config.showMarginCutLabels,
            orderLabel: orderLabel,
            iccProfilesDirectory: iccProfilesDirectory,
            cmykProfileURLOverride: cmykProfileURLOverride
        )
    }
}

/// Errors thrown during streaming 300 DPI PDF export.
public enum PdfExportError: Error, Sendable, Equatable, LocalizedError {
    case emptyLayout
    case invalidTargetDpi(Int)
    case invalidPaperDimensions(widthMm: Double, heightMm: Double)
    case pdfContextCreationFailed(URL)
    case missingSourceAsset(itemId: String, url: URL)
    case unreadablePdfSource(URL, pageIndex: Int)

    public var errorDescription: String? {
        switch self {
        case .emptyLayout:
            return "Cannot export PDF for an empty layout."
        case .invalidTargetDpi(let dpi):
            return "Unsupported target export DPI: \(dpi)."
        case .invalidPaperDimensions(let widthMm, let heightMm):
            return "Invalid sheet dimensions: \(widthMm)x\(heightMm) mm."
        case .pdfContextCreationFailed(let url):
            return "Could not open PDF context for writing at '\(url.path)'."
        case .missingSourceAsset(let itemId, let url):
            return "Missing source file for item '\(itemId)' at '\(url.path)'."
        case .unreadablePdfSource(let url, let pageIndex):
            return "Could not read PDF page \(pageIndex) from '\(url.lastPathComponent)'."
        }
    }
}

/// Contract defined in `RenderAndPrintContract.md` for streaming 300 DPI PDF export.
public protocol PdfExportServiceProtocol: Sendable {
    func exportLayoutToPdf(
        layout: LayoutResult,
        itemsById: [String: OrderPhotoItem],
        resolvedSourceURLs: [String: URL],
        printerConfig: PrinterConfiguration?,
        applyPrinterCalibration: Bool,
        outputPdfURL: URL,
        targetDpi: Int,
        onProgress: @Sendable (PdfExportProgress) -> Void
    ) async throws -> PdfExportSummary
}
