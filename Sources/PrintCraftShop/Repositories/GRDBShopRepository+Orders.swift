import Foundation
import GRDB
import PrintCraftCore

extension GRDBShopRepository {
    // MARK: - Orders & Kanban

    public func createOrder(_ draft: NewOrderDraft) async throws -> PrintOrderAggregate {
        let validatedOrderId = try IDValidator.validateOrderID(draft.id)
        let normalizedCode = draft.orderCode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedCode.isEmpty else {
            throw ShopRepositoryError.invalidOrderCode
        }
        let normalizedName = draft.orderName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedName.isEmpty else {
            throw ShopRepositoryError.invalidOrderName
        }

        let now = Date()
        let initialOrder = makePrintOrder(
            from: draft,
            validatedId: validatedOrderId,
            orderCode: normalizedCode,
            orderName: normalizedName,
            now: now
        )
        let normalizedItems = normalizeDraftItems(draft.items, orderId: validatedOrderId)
        let normalizedAddons = normalizeDraftAddons(draft.addons, orderId: validatedOrderId)
        let normalizedMeta3D = draft.metadata3D.map { normalizeMetadata3D($0, orderId: validatedOrderId) }
        let shouldAutoPrice = !initialOrder.isInternalBatchRun
            && initialOrder.layoutMode != .batch
            && draft.totalAmountVnd <= 0
            && hasBillablePricingInputs(order: initialOrder, items: normalizedItems, addons: normalizedAddons)

        return try await database.dbWriter.write { database in
            if let customerId = initialOrder.customerId,
               !(try Customer.exists(database, key: customerId)) {
                throw ShopRepositoryError.customerNotFound(customerId)
            }

            var persistedOrder = initialOrder
            try persistedOrder.insert(database)
            for item in normalizedItems {
                try item.insert(database)
            }
            for addon in normalizedAddons {
                try addon.insert(database)
            }
            if let normalizedMeta3D {
                try normalizedMeta3D.insert(database)
            }

            if shouldAutoPrice {
                _ = try Self.computeAndPersistOrderPricing(
                    order: &persistedOrder,
                    in: database,
                    overridePaidAmountVnd: max(0, draft.paidAmountVnd),
                    now: now
                )
            } else {
                try Self.recalculateCustomerCounters(customerId: persistedOrder.customerId, in: database, now: now)
            }

            return try Self.loadOrderAggregate(orderId: persistedOrder.id, in: database)
                ?? PrintOrderAggregate(order: persistedOrder)
        }
    }

    public func fetchOrder(id: String) async throws -> PrintOrderAggregate? {
        try await database.dbWriter.read { database in
            try Self.loadOrderAggregate(orderId: id, in: database)
        }
    }

    public func fetchKanbanOrders(filter: KanbanFilter) async throws -> [OrderStatus: [PrintOrderSummary]] {
        let summaries = try await database.dbWriter.read { database in
            let rows = try fetchKanbanSummaryRows(filter: filter, in: database)
            return try rows.map { row in
                let order = try PrintOrder(row: row)
                return PrintOrderSummary(
                    order: order,
                    customerName: row["customer_name"],
                    customerPhone: row["customer_phone"],
                    totalPhotoCount: row["total_photo_count"] ?? 0,
                    itemCount: row["item_count"] ?? 0,
                    blurryItemCount: row["blurry_item_count"] ?? 0
                )
            }
        }

        var grouped: [OrderStatus: [PrintOrderSummary]] = Dictionary(
            uniqueKeysWithValues: OrderStatus.allCases.map { ($0, []) }
        )
        for summary in summaries {
            grouped[summary.order.status, default: []].append(summary)
        }
        return grouped
    }

    public func updateOrder(_ order: PrintOrder) async throws -> PrintOrder {
        try await database.dbWriter.write { database in
            guard let existing = try PrintOrder.fetchOne(database, key: order.id) else {
                throw ShopRepositoryError.orderNotFound(order.id)
            }
            var copy = order
            let now = Date()
            copy.updatedAt = now
            try copy.update(database)

            let items = try OrderPhotoItem.filter(Column("order_id") == copy.id).fetchAll(database)
            let addons = try OrderAddonItem.filter(Column("order_id") == copy.id).fetchAll(database)
            let hasBillable = !copy.isInternalBatchRun
                && copy.layoutMode != .batch
                && hasBillablePricingInputs(order: copy, items: items, addons: addons)
            if hasBillable {
                _ = try Self.computeAndPersistOrderPricing(order: &copy, in: database, now: now)
            } else {
                if existing.customerId != copy.customerId {
                    try Self.recalculateCustomerCounters(customerId: existing.customerId, in: database, now: now)
                }
                try Self.recalculateCustomerCounters(customerId: copy.customerId, in: database, now: now)
            }
            return try PrintOrder.fetchOne(database, key: copy.id) ?? copy
        }
    }

    public func updateOrderStatus(orderId: String, to status: OrderStatus) async throws -> PrintOrder {
        try await database.dbWriter.write { database in
            guard var order = try PrintOrder.fetchOne(database, key: orderId) else {
                throw ShopRepositoryError.orderNotFound(orderId)
            }
            order.status = status
            if status != .delivered {
                order.purgedAt = nil
            }
            order.updatedAt = Date()
            try order.update(database)
            return order
        }
    }

    public func recordPayment(orderId: String, paidAmountVnd: Int64) async throws -> PrintOrder {
        guard paidAmountVnd >= 0 else {
            throw ShopRepositoryError.invalidPaymentAmount(paidAmountVnd)
        }
        return try await database.dbWriter.write { database in
            guard var order = try PrintOrder.fetchOne(database, key: orderId) else {
                throw ShopRepositoryError.orderNotFound(orderId)
            }
            let now = Date()
            if order.isInternalBatchRun || order.layoutMode == .batch {
                order.paidAmountVnd = 0
                order.unpaidAmountVnd = 0
                order.paymentStatus = .paid
            } else {
                let clampedPaid = min(order.totalAmountVnd, paidAmountVnd)
                order.paidAmountVnd = clampedPaid
                order.unpaidAmountVnd = max(0, order.totalAmountVnd - clampedPaid)
                order.paymentStatus = order.unpaidAmountVnd == 0 ? .paid : .unpaid
            }
            order.updatedAt = now
            try order.update(database)
            try Self.recalculateCustomerCounters(customerId: order.customerId, in: database, now: now)
            return order
        }
    }

    public func cloneOrder(sourceOrderId: String, newOrderName: String?) async throws -> PrintOrderAggregate {
        try await database.dbWriter.write { database in
            guard let source = try PrintOrder.fetchOne(database, key: sourceOrderId) else {
                throw ShopRepositoryError.orderNotFound(sourceOrderId)
            }
            let now = Date()
            let cloned = makeClonedOrder(from: source, newOrderName: newOrderName, now: now)
            try cloned.insert(database)
            try Self.recalculateCustomerCounters(customerId: cloned.customerId, in: database, now: now)
            return try Self.loadOrderAggregate(orderId: cloned.id, in: database)
                ?? PrintOrderAggregate(order: cloned)
        }
    }

    public func markOriginOrdersPrinted(batchOrderId: String) async throws -> [PrintOrder] {
        try await database.dbWriter.write { database in
            guard try PrintOrder.exists(database, key: batchOrderId) else {
                throw ShopRepositoryError.orderNotFound(batchOrderId)
            }
            let originIds = try String.fetchAll(
                database,
                sql: """
                SELECT DISTINCT source_origin_order_id
                FROM order_photo_items
                WHERE order_id = ? AND source_origin_order_id IS NOT NULL
                """,
                arguments: [batchOrderId]
            ).filter { $0 != batchOrderId }

            guard !originIds.isEmpty else { return [] }
            let now = Date()
            var originOrders = try PrintOrder
                .filter(keys: originIds)
                .order(Column("created_at").asc, Column("id").asc)
                .fetchAll(database)

            for index in originOrders.indices {
                if originOrders[index].status == .new || originOrders[index].status == .inProgress {
                    originOrders[index].status = .printed
                    originOrders[index].updatedAt = now
                    try originOrders[index].update(database)
                }
            }
            return originOrders
        }
    }
}

private extension GRDBShopRepository {
    func makePrintOrder(
        from draft: NewOrderDraft,
        validatedId: String,
        orderCode: String,
        orderName: String,
        now: Date
    ) -> PrintOrder {
        PrintOrder(
            id: validatedId,
            orderCode: orderCode,
            orderName: orderName,
            orderKind: draft.orderKind,
            customerId: draft.customerId,
            status: draft.status,
            totalAmountVnd: draft.totalAmountVnd,
            paidAmountVnd: draft.paidAmountVnd,
            paperSize: draft.paperSize,
            customPaperWidthMm: draft.customPaperWidthMm,
            customPaperHeightMm: draft.customPaperHeightMm,
            layoutMode: draft.layoutMode,
            gapBetweenPhotosMm: draft.gapBetweenPhotosMm,
            marginTopMm: draft.marginTopMm,
            marginBottomMm: draft.marginBottomMm,
            marginLeftMm: draft.marginLeftMm,
            marginRightMm: draft.marginRightMm,
            bleedMarginMm: draft.bleedMarginMm,
            hasCutLines: draft.hasCutLines,
            cutLineStyle: draft.cutLineStyle,
            cutLineThicknessPt: draft.cutLineThicknessPt,
            cutLineContrastMode: draft.cutLineContrastMode,
            manualCutOptimization: draft.manualCutOptimization,
            showMarginCutLabels: draft.showMarginCutLabels,
            primaryServiceId: draft.primaryServiceId,
            presetId: draft.presetId,
            templateId: draft.templateId,
            printTarget: draft.printTarget,
            applyPrinterCalibrationToPdf: draft.applyPrinterCalibrationToPdf,
            isInternalBatchRun: draft.isInternalBatchRun,
            targetPrinterId: draft.targetPrinterId,
            storageMode: draft.storageMode,
            exportedPdfRelPath: draft.exportedPdfRelPath,
            purgedAt: nil,
            createdAt: now,
            updatedAt: now
        )
    }

    func makeClonedOrder(from source: PrintOrder, newOrderName: String?, now: Date) -> PrintOrder {
        let trimmedName = newOrderName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedName: String = if let trimmedName, !trimmedName.isEmpty {
            trimmedName
        } else {
            "\(source.orderName) (Bản sao)"
        }
        return PrintOrder(
            id: "ord_\(UUID().uuidString.lowercased())",
            orderCode: "ORD-\(String(UUID().uuidString.prefix(8)).uppercased())",
            orderName: resolvedName,
            orderKind: source.orderKind,
            customerId: source.customerId,
            status: .new,
            totalAmountVnd: 0,
            paidAmountVnd: 0,
            paperSize: source.paperSize,
            customPaperWidthMm: source.customPaperWidthMm,
            customPaperHeightMm: source.customPaperHeightMm,
            layoutMode: source.layoutMode,
            gapBetweenPhotosMm: source.gapBetweenPhotosMm,
            marginTopMm: source.marginTopMm,
            marginBottomMm: source.marginBottomMm,
            marginLeftMm: source.marginLeftMm,
            marginRightMm: source.marginRightMm,
            bleedMarginMm: source.bleedMarginMm,
            hasCutLines: source.hasCutLines,
            cutLineStyle: source.cutLineStyle,
            cutLineThicknessPt: source.cutLineThicknessPt,
            cutLineContrastMode: source.cutLineContrastMode,
            manualCutOptimization: source.manualCutOptimization,
            showMarginCutLabels: source.showMarginCutLabels,
            primaryServiceId: source.primaryServiceId,
            presetId: source.presetId,
            templateId: source.templateId,
            printTarget: source.printTarget,
            applyPrinterCalibrationToPdf: source.applyPrinterCalibrationToPdf,
            isInternalBatchRun: source.isInternalBatchRun,
            targetPrinterId: source.targetPrinterId,
            storageMode: source.storageMode,
            exportedPdfRelPath: nil,
            purgedAt: nil,
            createdAt: now,
            updatedAt: now
        )
    }

    func normalizeDraftItems(_ items: [OrderPhotoItem], orderId: String) -> [OrderPhotoItem] {
        let hasUniqueSlots = Set(items.map(\.slotOrder)).count == items.count
        return items.enumerated().map { index, item in
            var copy = item
            copy.orderId = orderId
            if !hasUniqueSlots {
                copy.slotOrder = index
            }
            return copy
        }
    }

    func normalizeDraftAddons(_ addons: [OrderAddonItem], orderId: String) -> [OrderAddonItem] {
        addons.map { addon in
            var copy = addon
            copy.orderId = orderId
            return copy
        }
    }

    func normalizeMetadata3D(_ metadata: Order3DMetadata, orderId: String) -> Order3DMetadata {
        Order3DMetadata(
            orderId: orderId,
            projectRefId: metadata.projectRefId,
            modelEngineId: metadata.modelEngineId,
            targetHeightMm: metadata.targetHeightMm,
            estimatedVolumeCm3: metadata.estimatedVolumeCm3,
            partCount: metadata.partCount,
            connectorToleranceMm: metadata.connectorToleranceMm,
            manifestRelPath: metadata.manifestRelPath
        )
    }

    func hasBillablePricingInputs(
        order: PrintOrder,
        items: [OrderPhotoItem],
        addons: [OrderAddonItem]
    ) -> Bool {
        if !addons.isEmpty {
            return true
        }
        if order.primaryServiceId != nil && !items.isEmpty {
            return true
        }
        return items.contains { $0.serviceItemId != nil }
    }

    func fetchKanbanSummaryRows(filter: KanbanFilter, in database: Database) throws -> [Row] {
        var conditions: [String] = []
        var arguments: [DatabaseValueConvertible] = []

        if filter.onlyUnpaid {
            conditions.append("po.unpaid_amount_vnd > 0")
        }
        if let kind = filter.orderKind {
            conditions.append("po.order_kind = ?")
            arguments.append(kind.rawValue)
        }
        if let customerId = filter.customerId {
            conditions.append("po.customer_id = ?")
            arguments.append(customerId)
        }
        if !filter.includeInternalBatchRuns {
            conditions.append("po.is_internal_batch_run = 0 AND po.layout_mode != 'batch'")
        }
        if let search = filter.searchText?.trimmingCharacters(in: .whitespacesAndNewlines),
           !search.isEmpty {
            let escaped = escapeLikePattern(search)
            let pattern = "%\(escaped)%"
            conditions.append(
                "(po.order_code LIKE ? ESCAPE '\\' OR po.order_name LIKE ? ESCAPE '\\' "
                    + "OR c.full_name LIKE ? ESCAPE '\\' OR c.phone LIKE ? ESCAPE '\\')"
            )
            arguments.append(contentsOf: [pattern, pattern, pattern, pattern])
        }

        let whereClause = conditions.isEmpty ? "" : "WHERE " + conditions.joined(separator: " AND ")
        let sql = """
        SELECT
            po.*,
            c.full_name AS customer_name,
            c.phone AS customer_phone,
            COALESCE(SUM(opi.quantity), 0) AS total_photo_count,
            COUNT(opi.id) AS item_count,
            COALESCE(SUM(CASE WHEN opi.is_blurry_warning != 0 THEN 1 ELSE 0 END), 0) AS blurry_item_count
        FROM print_orders po
        LEFT JOIN customers c ON c.id = po.customer_id
        LEFT JOIN order_photo_items opi ON opi.order_id = po.id
        \(whereClause)
        GROUP BY po.id
        ORDER BY po.updated_at DESC, po.created_at DESC
        """
        return try Row.fetchAll(database, sql: sql, arguments: StatementArguments(arguments))
    }

    func escapeLikePattern(_ raw: String) -> String {
        raw
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "%", with: "\\%")
            .replacingOccurrences(of: "_", with: "\\_")
    }
}
