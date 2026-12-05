import Foundation

public struct PrintOrder: Sendable, Codable, Equatable, Hashable, Identifiable {
    public let id: String
    public var orderCode: String
    public var orderName: String
    public var orderKind: OrderKind
    public var customerId: String?
    public var status: OrderStatus
    public var paymentStatus: PaymentStatus
    public var totalAmountVnd: Int64
    public var paidAmountVnd: Int64
    public var unpaidAmountVnd: Int64
    public var paperSize: PaperSize
    public var customPaperWidthMm: Double?
    public var customPaperHeightMm: Double?
    public var layoutMode: LayoutMode
    public var gapBetweenPhotosMm: Double
    public var marginTopMm: Double
    public var marginBottomMm: Double
    public var marginLeftMm: Double
    public var marginRightMm: Double
    public var bleedMarginMm: Double
    public var hasCutLines: Bool
    public var cutLineStyle: CutLineStyle
    public var cutLineThicknessPt: Double
    public var cutLineContrastMode: CutLineContrastMode
    public var manualCutOptimization: Bool
    public var showMarginCutLabels: Bool
    public var primaryServiceId: String?
    public var presetId: String?
    public var templateId: String?
    public var printTarget: PrintTarget
    public var applyPrinterCalibrationToPdf: Bool
    public var isInternalBatchRun: Bool
    public var targetPrinterId: String?
    public var storageMode: StorageMode
    public var exportedPdfRelPath: String?
    public var purgedAt: Date?
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: String = "ord_\(UUID().uuidString.lowercased())",
        orderCode: String,
        orderName: String,
        orderKind: OrderKind = .photo2D,
        customerId: String? = nil,
        status: OrderStatus = .new,
        totalAmountVnd: Int64 = 0,
        paidAmountVnd: Int64 = 0,
        paperSize: PaperSize = .a4,
        customPaperWidthMm: Double? = nil,
        customPaperHeightMm: Double? = nil,
        layoutMode: LayoutMode = .grid,
        gapBetweenPhotosMm: Double = 2.0,
        marginTopMm: Double = 5.0,
        marginBottomMm: Double = 5.0,
        marginLeftMm: Double = 5.0,
        marginRightMm: Double = 5.0,
        bleedMarginMm: Double = 1.5,
        hasCutLines: Bool = true,
        cutLineStyle: CutLineStyle = .marginTicks,
        cutLineThicknessPt: Double = 0.35,
        cutLineContrastMode: CutLineContrastMode = .highContrastDualTone,
        manualCutOptimization: Bool = true,
        showMarginCutLabels: Bool = true,
        primaryServiceId: String? = nil,
        presetId: String? = nil,
        templateId: String? = nil,
        printTarget: PrintTarget = .exportPdf,
        applyPrinterCalibrationToPdf: Bool = false,
        isInternalBatchRun: Bool = false,
        targetPrinterId: String? = nil,
        storageMode: StorageMode = .bookmarkReference,
        exportedPdfRelPath: String? = nil,
        purgedAt: Date? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        let effectiveBatch = isInternalBatchRun || layoutMode == .batch
        let normalizedTotal: Int64 = effectiveBatch ? 0 : max(0, totalAmountVnd)
        let normalizedPaid: Int64 = effectiveBatch ? 0 : min(max(0, paidAmountVnd), normalizedTotal)
        let computedUnpaid = max(0, normalizedTotal - normalizedPaid)

        self.id = id.trimmedBounded(maxLength: 44, fallback: "ord_\(UUID().uuidString.lowercased())")
        self.orderCode = orderCode.trimmedBounded(maxLength: 64)
        self.orderName = orderName.trimmedBounded(maxLength: 120)
        self.orderKind = orderKind
        self.customerId = effectiveBatch ? nil : customerId.optionalTrimmedBounded(maxLength: 80)
        self.status = status
        self.totalAmountVnd = normalizedTotal
        self.paidAmountVnd = normalizedPaid
        self.unpaidAmountVnd = computedUnpaid
        self.paymentStatus = computedUnpaid == 0 ? .paid : .unpaid
        self.paperSize = paperSize
        if paperSize == .custom {
            self.customPaperWidthMm = customPaperWidthMm.map { $0.clampedFinite(to: 10.0...1500.0, fallback: 210.0) }
            self.customPaperHeightMm = customPaperHeightMm.map { $0.clampedFinite(to: 10.0...1500.0, fallback: 297.0) }
        } else {
            self.customPaperWidthMm = nil
            self.customPaperHeightMm = nil
        }
        self.layoutMode = layoutMode
        self.gapBetweenPhotosMm = gapBetweenPhotosMm.clampedFinite(to: 0.0...50.0, fallback: 2.0)
        self.marginTopMm = marginTopMm.clampedFinite(to: 0.0...100.0, fallback: 5.0)
        self.marginBottomMm = marginBottomMm.clampedFinite(to: 0.0...100.0, fallback: 5.0)
        self.marginLeftMm = marginLeftMm.clampedFinite(to: 0.0...100.0, fallback: 5.0)
        self.marginRightMm = marginRightMm.clampedFinite(to: 0.0...100.0, fallback: 5.0)
        self.bleedMarginMm = bleedMarginMm.clampedFinite(to: 0.0...20.0, fallback: 1.5)
        self.hasCutLines = hasCutLines
        self.cutLineStyle = cutLineStyle
        self.cutLineThicknessPt = cutLineThicknessPt.clampedFinite(to: 0.25...1.0, fallback: 0.35)
        self.cutLineContrastMode = cutLineContrastMode
        self.manualCutOptimization = manualCutOptimization
        self.showMarginCutLabels = showMarginCutLabels
        self.primaryServiceId = primaryServiceId.optionalTrimmedBounded(maxLength: 80)
        self.presetId = presetId.optionalTrimmedBounded(maxLength: 80)
        self.templateId = templateId.optionalTrimmedBounded(maxLength: 80)
        self.printTarget = printTarget
        self.applyPrinterCalibrationToPdf = applyPrinterCalibrationToPdf
        self.isInternalBatchRun = effectiveBatch
        self.targetPrinterId = targetPrinterId.optionalTrimmedBounded(maxLength: 80)
        self.storageMode = storageMode
        self.exportedPdfRelPath = exportedPdfRelPath.optionalTrimmedBounded(maxLength: 512)
        self.purgedAt = purgedAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
