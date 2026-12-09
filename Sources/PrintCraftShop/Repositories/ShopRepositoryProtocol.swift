import Foundation
import PrintCraftCore

/// Input payload for creating a new 2D, 3D, or internal batch print order.
public struct NewOrderDraft: Sendable, Codable, Equatable, Hashable {
    public var id: String
    public var orderCode: String
    public var orderName: String
    public var orderKind: OrderKind
    public var customerId: String?
    public var status: OrderStatus
    public var totalAmountVnd: Int64
    public var paidAmountVnd: Int64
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
    public var items: [OrderPhotoItem]
    public var addons: [OrderAddonItem]
    public var metadata3D: Order3DMetadata?

    public init(
        id: String = "ord_\(UUID().uuidString.lowercased())",
        orderCode: String = "ORD-\(String(UUID().uuidString.prefix(8)).uppercased())",
        orderName: String = "Đơn mới",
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
        items: [OrderPhotoItem] = [],
        addons: [OrderAddonItem] = [],
        metadata3D: Order3DMetadata? = nil
    ) {
        self.id = id
        self.orderCode = orderCode
        self.orderName = orderName
        self.orderKind = orderKind
        self.customerId = customerId
        self.status = status
        self.totalAmountVnd = totalAmountVnd
        self.paidAmountVnd = paidAmountVnd
        self.paperSize = paperSize
        self.customPaperWidthMm = customPaperWidthMm
        self.customPaperHeightMm = customPaperHeightMm
        self.layoutMode = layoutMode
        self.gapBetweenPhotosMm = gapBetweenPhotosMm
        self.marginTopMm = marginTopMm
        self.marginBottomMm = marginBottomMm
        self.marginLeftMm = marginLeftMm
        self.marginRightMm = marginRightMm
        self.bleedMarginMm = bleedMarginMm
        self.hasCutLines = hasCutLines
        self.cutLineStyle = cutLineStyle
        self.cutLineThicknessPt = cutLineThicknessPt
        self.cutLineContrastMode = cutLineContrastMode
        self.manualCutOptimization = manualCutOptimization
        self.showMarginCutLabels = showMarginCutLabels
        self.primaryServiceId = primaryServiceId
        self.presetId = presetId
        self.templateId = templateId
        self.printTarget = printTarget
        self.applyPrinterCalibrationToPdf = applyPrinterCalibrationToPdf
        self.isInternalBatchRun = isInternalBatchRun
        self.targetPrinterId = targetPrinterId
        self.storageMode = storageMode
        self.exportedPdfRelPath = exportedPdfRelPath
        self.items = items
        self.addons = addons
        self.metadata3D = metadata3D
    }
}

/// Complete hydrated order graph with customer, photo items, addons, and optional 3D metadata.
public struct PrintOrderAggregate: Sendable, Codable, Equatable, Hashable {
    public let order: PrintOrder
    public let customer: Customer?
    public let items: [OrderPhotoItem]
    public let addons: [OrderAddonItem]
    public let metadata3D: Order3DMetadata?

    public init(
        order: PrintOrder,
        customer: Customer? = nil,
        items: [OrderPhotoItem] = [],
        addons: [OrderAddonItem] = [],
        metadata3D: Order3DMetadata? = nil
    ) {
        self.order = order
        self.customer = customer
        self.items = items
        self.addons = addons
        self.metadata3D = metadata3D
    }
}

/// Lightweight order card summary used in Kanban columns.
public struct PrintOrderSummary: Sendable, Codable, Equatable, Hashable, Identifiable {
    public var id: String { order.id }
    public let order: PrintOrder
    public let customerName: String?
    public let customerPhone: String?
    public let totalPhotoCount: Int
    public let itemCount: Int
    public let blurryItemCount: Int

    public init(
        order: PrintOrder,
        customerName: String? = nil,
        customerPhone: String? = nil,
        totalPhotoCount: Int = 0,
        itemCount: Int = 0,
        blurryItemCount: Int = 0
    ) {
        self.order = order
        self.customerName = customerName
        self.customerPhone = customerPhone
        self.totalPhotoCount = max(0, totalPhotoCount)
        self.itemCount = max(0, itemCount)
        self.blurryItemCount = max(0, blurryItemCount)
    }
}

/// Query filter for Kanban board columns.
public struct KanbanFilter: Sendable, Codable, Equatable, Hashable {
    public var onlyUnpaid: Bool
    public var orderKind: OrderKind?
    public var customerId: String?
    public var searchText: String?
    public var includeInternalBatchRuns: Bool

    public init(
        onlyUnpaid: Bool = false,
        orderKind: OrderKind? = nil,
        customerId: String? = nil,
        searchText: String? = nil,
        includeInternalBatchRuns: Bool = true
    ) {
        self.onlyUnpaid = onlyUnpaid
        self.orderKind = orderKind
        self.customerId = customerId
        self.searchText = searchText
        self.includeInternalBatchRuns = includeInternalBatchRuns
    }
}

/// CRM customer profile paired with chronological order history.
public struct CustomerDetailSummary: Sendable, Codable, Equatable, Hashable {
    public let customer: Customer
    public let orders: [PrintOrder]

    public init(customer: Customer, orders: [PrintOrder] = []) {
        self.customer = customer
        self.orders = orders
    }
}

/// Non-destructive color adjustment values applied across order items.
public struct ColorAdjustmentValues: Sendable, Codable, Equatable, Hashable {
    public var brightness: Double
    public var contrast: Double
    public var temperature: Double
    public var colorPreset: ColorPresetName

    public init(
        brightness: Double = 0.0,
        contrast: Double = 0.0,
        temperature: Double = 0.0,
        colorPreset: ColorPresetName = .none
    ) {
        self.brightness = Self.clampAdjustment(brightness)
        self.contrast = Self.clampAdjustment(contrast)
        self.temperature = Self.clampAdjustment(temperature)
        self.colorPreset = colorPreset
    }

    private static func clampAdjustment(_ value: Double) -> Double {
        guard value.isFinite else { return 0.0 }
        return min(max(value, -100.0), 100.0)
    }
}

/// Summary of purged disk artifacts from delivered orders.
public struct PurgeReport: Sendable, Codable, Equatable, Hashable {
    public let purgedOrderIds: [String]
    public let removedArtifactCount: Int
    public let freedBytes: Int64
    public let purgedAt: Date

    public init(
        purgedOrderIds: [String] = [],
        removedArtifactCount: Int = 0,
        freedBytes: Int64 = 0,
        purgedAt: Date = Date()
    ) {
        self.purgedOrderIds = purgedOrderIds
        self.removedArtifactCount = max(0, removedArtifactCount)
        self.freedBytes = max(0, freedBytes)
        self.purgedAt = purgedAt
    }
}

/// Errors surfaced by `ShopRepositoryProtocol` operations.
public enum ShopRepositoryError: Error, Sendable, Equatable {
    case customerNotFound(String)
    case orderNotFound(String)
    case invalidOrderCode
    case invalidOrderName
    case invalidPaymentAmount(Int64)
    case invalidSlotReorder
    case backupFailed(String)
}

/// Unified persistence and operational contract for PrintCraft Studio Shop Ops.
public protocol ShopRepositoryProtocol: Sendable {
    // Customers & FTS5 CRM
    func upsertCustomer(_ customer: Customer) async throws -> Customer
    func searchCustomers(query: String, limit: Int) async throws -> [Customer]
    func fetchCustomerSummary(id: String) async throws -> CustomerDetailSummary?

    // Orders & Kanban
    func createOrder(_ draft: NewOrderDraft) async throws -> PrintOrderAggregate
    func fetchOrder(id: String) async throws -> PrintOrderAggregate?
    func fetchKanbanOrders(filter: KanbanFilter) async throws -> [OrderStatus: [PrintOrderSummary]]
    func updateOrder(_ order: PrintOrder) async throws -> PrintOrder
    func updateOrderStatus(orderId: String, to status: OrderStatus) async throws -> PrintOrder
    func recordPayment(orderId: String, paidAmountVnd: Int64) async throws -> PrintOrder
    func cloneOrder(sourceOrderId: String, newOrderName: String?) async throws -> PrintOrderAggregate

    // Items, Swaps, Batch Edits & Pricing
    func addPhotoItems(orderId: String, items: [OrderPhotoItem]) async throws -> PrintOrderAggregate
    func savePhotoItems(orderId: String, items: [OrderPhotoItem]) async throws -> PrintOrderAggregate
    func saveOrderAddons(orderId: String, addons: [OrderAddonItem]) async throws -> PrintOrderAggregate
    func reorderPhotoSlots(orderId: String, orderedItemIds: [String]) async throws -> [OrderPhotoItem]
    func applyColorAdjustmentsToAllItems(
        orderId: String,
        adjustments: ColorAdjustmentValues
    ) async throws -> [OrderPhotoItem]
    func recalculateOrderPricing(orderId: String) async throws -> OrderPricingBreakdown

    func markOriginOrdersPrinted(batchOrderId: String) async throws -> [PrintOrder]

    // Services, Presets, Templates, Printers & AI Models
    func listServices(kind: OrderKind?) async throws -> [ServiceItem]
    func upsertService(_ service: ServiceItem) async throws -> ServiceItem
    func listPresets() async throws -> [PrintPreset]
    func upsertPreset(_ preset: PrintPreset) async throws -> PrintPreset
    func listTemplates(category: TemplateCategory?, season: SeasonType?) async throws -> [PrintTemplate]
    func listPrinters() async throws -> [PrinterConfiguration]
    func upsertPrinter(_ printer: PrinterConfiguration) async throws -> PrinterConfiguration
    func syncInstalledAIModels(_ models: [InstalledAIModel]) async throws

    // Backup & Auto-Purge
    func performSafeSQLiteBackup(keepLastCount: Int) async throws -> URL
    func purgeDeliveredOrderArtifacts(olderThanDays: Int) async throws -> PurgeReport
}
