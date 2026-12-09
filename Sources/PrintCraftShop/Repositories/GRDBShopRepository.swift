import Foundation
import GRDB
import PrintCraftCore

/// GRDB-backed repository implementing CRM FTS5 search, order lifecycle, pricing sync, and maintenance.
public final class GRDBShopRepository: ShopRepositoryProtocol, Sendable {
    public let database: AppDatabase
    public let storagePaths: StoragePaths

    public init(database: AppDatabase, storagePaths: StoragePaths = .standard) {
        self.database = database
        self.storagePaths = storagePaths
    }

    // MARK: - Customers & FTS5 CRM

    public func upsertCustomer(_ customer: Customer) async throws -> Customer {
        try await database.dbWriter.write { database in
            try customer.save(database)
            try Self.recalculateCustomerCounters(
                customerId: customer.id,
                in: database,
                now: customer.updatedAt
            )
            return try Customer.fetchOne(database, key: customer.id) ?? customer
        }
    }

    public func searchCustomers(query: String, limit: Int) async throws -> [Customer] {
        let clampedLimit = max(0, limit)
        guard clampedLimit > 0 else { return [] }

        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return try await database.dbWriter.read { database in
                try Customer
                    .order(Column("updated_at").desc, Column("full_name").asc)
                    .limit(clampedLimit)
                    .fetchAll(database)
            }
        }

        guard let ftsExpression = Self.buildFTS5Query(from: trimmed) else {
            return []
        }

        return try await database.dbWriter.read { database in
            try Customer.fetchAll(
                database,
                sql: """
                SELECT c.*
                FROM customers c
                JOIN customers_fts fts ON c.rowid = fts.rowid
                WHERE customers_fts MATCH ?
                ORDER BY bm25(customers_fts), c.updated_at DESC
                LIMIT ?
                """,
                arguments: [ftsExpression, clampedLimit]
            )
        }
    }

    public func fetchCustomerSummary(id: String) async throws -> CustomerDetailSummary? {
        try await database.dbWriter.read { database in
            guard let customer = try Customer.fetchOne(database, key: id) else {
                return nil
            }
            let orders = try PrintOrder
                .filter(Column("customer_id") == id)
                .order(Column("created_at").desc, Column("id").desc)
                .fetchAll(database)
            return CustomerDetailSummary(customer: customer, orders: orders)
        }
    }

    // MARK: - Catalog: Services, Presets, Templates, Printers

    public func listServices(kind: OrderKind?) async throws -> [ServiceItem] {
        try await database.dbWriter.read { database in
            var request = ServiceItem.all()
            if let kind {
                request = request.filter(Column("applicable_kind") == kind.rawValue)
            }
            return try request
                .order(Column("is_addon").asc, Column("name").asc)
                .fetchAll(database)
        }
    }

    public func upsertService(_ service: ServiceItem) async throws -> ServiceItem {
        try await database.dbWriter.write { database in
            try service.save(database)
            return service
        }
    }

    public func listPresets() async throws -> [PrintPreset] {
        try await database.dbWriter.read { database in
            try PrintPreset
                .order(Column("preset_name").asc)
                .fetchAll(database)
        }
    }

    public func upsertPreset(_ preset: PrintPreset) async throws -> PrintPreset {
        try await database.dbWriter.write { database in
            try preset.save(database)
            return preset
        }
    }

    public func listTemplates(category: TemplateCategory?, season: SeasonType?) async throws -> [PrintTemplate] {
        try await database.dbWriter.read { database in
            var request = PrintTemplate.all()
            if let category {
                request = request.filter(Column("category") == category.rawValue)
            }
            if let season {
                request = request.filter(Column("season_type") == season.rawValue)
            }
            return try request
                .order(Column("is_built_in").desc, Column("rowid").asc)
                .fetchAll(database)
        }
    }

    public func listPrinters() async throws -> [PrinterConfiguration] {
        try await database.dbWriter.read { database in
            try PrinterConfiguration
                .order(Column("printer_name").asc)
                .fetchAll(database)
        }
    }

    public func upsertPrinter(_ printer: PrinterConfiguration) async throws -> PrinterConfiguration {
        try await database.dbWriter.write { database in
            try printer.save(database)
            return printer
        }
    }

    public func syncInstalledAIModels(_ models: [InstalledAIModel]) async throws {
        guard !models.isEmpty else { return }
        try await database.dbWriter.write { database in
            for model in models {
                try model.save(database)
            }
        }
    }

    // MARK: - Backup & Auto-Purge

    public func performSafeSQLiteBackup(keepLastCount: Int) async throws -> URL {
        let service = SQLiteBackupService(database: database, backupsDir: storagePaths.backupsDir)
        return try await service.performSafeBackup(keepLastCount: keepLastCount)
    }

    public func purgeDeliveredOrderArtifacts(olderThanDays: Int) async throws -> PurgeReport {
        let service = DeliveredOrderPurgeService(database: database, storagePaths: storagePaths)
        return try await service.purgeDeliveredOrderArtifacts(olderThanDays: olderThanDays)
    }
}

// MARK: - Shared Internal Helpers

extension GRDBShopRepository {
    static func buildFTS5Query(from rawQuery: String) -> String? {
        let sanitized = rawQuery
            .replacingOccurrences(of: "\"", with: " ")
            .replacingOccurrences(of: "\0", with: " ")
        let tokens = sanitized
            .split(whereSeparator: \.isWhitespace)
            .map(String.init)
            .filter { token in
                token.contains { $0.isLetter || $0.isNumber }
            }
        guard !tokens.isEmpty else { return nil }
        return tokens
            .map { "\"\($0)\"*" }
            .joined(separator: " ")
    }

    static func recalculateCustomerCounters(
        customerId: String?,
        in database: Database,
        now: Date = Date()
    ) throws {
        guard let customerId,
              var customer = try Customer.fetchOne(database, key: customerId) else {
            return
        }

        let row = try Row.fetchOne(
            database,
            sql: """
            SELECT
                COUNT(*) AS order_count,
                COALESCE(SUM(total_amount_vnd), 0) AS total_spent,
                COALESCE(SUM(unpaid_amount_vnd), 0) AS outstanding_debt,
                MAX(created_at) AS last_order_date
            FROM print_orders
            WHERE customer_id = ?
              AND is_internal_batch_run = 0
              AND layout_mode != 'batch'
            """,
            arguments: [customerId]
        )

        customer.totalOrdersCount = max(0, row?["order_count"] ?? 0)
        customer.totalSpentVnd = max(0, row?["total_spent"] ?? Int64(0))
        customer.outstandingDebtVnd = max(0, row?["outstanding_debt"] ?? Int64(0))
        customer.lastOrderDate = row?["last_order_date"]
        customer.updatedAt = now
        try customer.update(database)
    }

    static func loadOrderAggregate(orderId: String, in database: Database) throws -> PrintOrderAggregate? {
        guard let order = try PrintOrder.fetchOne(database, key: orderId) else {
            return nil
        }
        let customer: Customer? = if let customerId = order.customerId {
            try Customer.fetchOne(database, key: customerId)
        } else {
            nil
        }
        let items = try OrderPhotoItem
            .filter(Column("order_id") == orderId)
            .order(Column("slot_order").asc, Column("id").asc)
            .fetchAll(database)
        let addons = try OrderAddonItem
            .filter(Column("order_id") == orderId)
            .order(Column("id").asc)
            .fetchAll(database)
        let metadata3D = try Order3DMetadata.fetchOne(database, key: orderId)

        return PrintOrderAggregate(
            order: order,
            customer: customer,
            items: items,
            addons: addons,
            metadata3D: metadata3D
        )
    }

    static func computeAndPersistOrderPricing(
        order: inout PrintOrder,
        in database: Database,
        overridePaidAmountVnd: Int64? = nil,
        now: Date = Date()
    ) throws -> OrderPricingBreakdown {
        let items = try OrderPhotoItem
            .filter(Column("order_id") == order.id)
            .order(Column("slot_order").asc, Column("id").asc)
            .fetchAll(database)
        let addons = try OrderAddonItem
            .filter(Column("order_id") == order.id)
            .order(Column("id").asc)
            .fetchAll(database)
        let metadata3D = try Order3DMetadata.fetchOne(database, key: order.id)

        let serviceIds = collectReferencedServiceIds(order: order, items: items, addons: addons)
        let services = try ServiceItem.filter(keys: Array(serviceIds)).fetchAll(database)
        let servicesById = Dictionary(uniqueKeysWithValues: services.map { ($0.id, $0) })

        var pricingOrder = order
        if let overridePaidAmountVnd {
            pricingOrder.paidAmountVnd = max(0, overridePaidAmountVnd)
        }

        let breakdown = TieredPricingCalculator.calculate(
            order: pricingOrder,
            items: items,
            addons: addons,
            servicesById: servicesById,
            metadata3D: metadata3D
        )

        order.totalAmountVnd = breakdown.totalAmountVnd
        order.paidAmountVnd = breakdown.paidAmountVnd
        order.unpaidAmountVnd = breakdown.unpaidAmountVnd
        order.paymentStatus = breakdown.unpaidAmountVnd == 0 ? .paid : .unpaid
        order.updatedAt = now
        try order.update(database)

        try recalculateCustomerCounters(customerId: order.customerId, in: database, now: now)
        return breakdown
    }

    private static func collectReferencedServiceIds(
        order: PrintOrder,
        items: [OrderPhotoItem],
        addons: [OrderAddonItem]
    ) -> Set<String> {
        var ids: Set<String> = []
        if let primaryId = order.primaryServiceId {
            ids.insert(primaryId)
        }
        for item in items {
            if let serviceId = item.serviceItemId {
                ids.insert(serviceId)
            }
        }
        for addon in addons {
            ids.insert(addon.serviceItemId)
        }
        return ids
    }
}
