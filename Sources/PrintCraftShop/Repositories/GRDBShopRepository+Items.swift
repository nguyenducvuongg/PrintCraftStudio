import Foundation
import GRDB
import PrintCraftCore

extension GRDBShopRepository {
    // MARK: - Items, Swaps, Batch Edits & Pricing

    public func addPhotoItems(orderId: String, items: [OrderPhotoItem]) async throws -> PrintOrderAggregate {
        try await database.dbWriter.write { database in
            guard var order = try PrintOrder.fetchOne(database, key: orderId) else {
                throw ShopRepositoryError.orderNotFound(orderId)
            }
            guard !items.isEmpty else {
                return try Self.loadOrderAggregate(orderId: orderId, in: database)
                    ?? PrintOrderAggregate(order: order)
            }

            let existingMaxSlot = try Int.fetchOne(
                database,
                sql: "SELECT MAX(slot_order) FROM order_photo_items WHERE order_id = ?",
                arguments: [orderId]
            ) ?? -1

            let normalized = normalizeIncomingPhotoItems(
                items,
                orderId: orderId,
                existingMaxSlot: existingMaxSlot
            )
            for item in normalized {
                try item.insert(database)
            }

            let now = Date()
            let isBillable = try !order.isInternalBatchRun
                && order.layoutMode != .batch
                && hasBillableService(order: order, items: normalized, in: database)
            if isBillable {
                _ = try Self.computeAndPersistOrderPricing(order: &order, in: database, now: now)
            } else {
                order.updatedAt = now
                try order.update(database)
            }

            return try Self.loadOrderAggregate(orderId: orderId, in: database)
                ?? PrintOrderAggregate(order: order)
        }
    }

    public func savePhotoItems(orderId: String, items: [OrderPhotoItem]) async throws -> PrintOrderAggregate {
        try await database.dbWriter.write { database in
            guard var order = try PrintOrder.fetchOne(database, key: orderId) else {
                throw ShopRepositoryError.orderNotFound(orderId)
            }
            guard !items.isEmpty else {
                return try Self.loadOrderAggregate(orderId: orderId, in: database)
                    ?? PrintOrderAggregate(order: order)
            }

            for item in items {
                var copy = item
                copy.orderId = orderId
                try copy.save(database)
            }

            let now = Date()
            let isBillable = try !order.isInternalBatchRun
                && order.layoutMode != .batch
                && hasBillableService(order: order, items: items, in: database)
            if isBillable {
                _ = try Self.computeAndPersistOrderPricing(order: &order, in: database, now: now)
            } else {
                order.updatedAt = now
                try order.update(database)
            }

            return try Self.loadOrderAggregate(orderId: orderId, in: database)
                ?? PrintOrderAggregate(order: order)
        }
    }

    public func saveOrderAddons(orderId: String, addons: [OrderAddonItem]) async throws -> PrintOrderAggregate {
        try await database.dbWriter.write { database in
            guard var order = try PrintOrder.fetchOne(database, key: orderId) else {
                throw ShopRepositoryError.orderNotFound(orderId)
            }
            try OrderAddonItem.filter(Column("order_id") == orderId).deleteAll(database)
            for addon in addons {
                var copy = addon
                copy.orderId = orderId
                try copy.insert(database)
            }
            let now = Date()
            if !order.isInternalBatchRun && order.layoutMode != .batch {
                _ = try Self.computeAndPersistOrderPricing(order: &order, in: database, now: now)
            } else {
                order.updatedAt = now
                try order.update(database)
            }
            return try Self.loadOrderAggregate(orderId: orderId, in: database)
                ?? PrintOrderAggregate(order: order)
        }
    }

    public func reorderPhotoSlots(orderId: String, orderedItemIds: [String]) async throws -> [OrderPhotoItem] {
        try await database.dbWriter.write { database in
            guard var order = try PrintOrder.fetchOne(database, key: orderId) else {
                throw ShopRepositoryError.orderNotFound(orderId)
            }
            let existing = try OrderPhotoItem
                .filter(Column("order_id") == orderId)
                .order(Column("slot_order").asc, Column("id").asc)
                .fetchAll(database)

            let existingIds = Set(existing.map(\.id))
            guard orderedItemIds.count == existing.count,
                  Set(orderedItemIds) == existingIds else {
                throw ShopRepositoryError.invalidSlotReorder
            }

            var itemsById = Dictionary(uniqueKeysWithValues: existing.map { ($0.id, $0) })
            var reordered: [OrderPhotoItem] = []
            reordered.reserveCapacity(orderedItemIds.count)

            for (slotIndex, itemId) in orderedItemIds.enumerated() {
                guard var item = itemsById[itemId] else {
                    throw ShopRepositoryError.invalidSlotReorder
                }
                item.slotOrder = slotIndex
                try item.update(database)
                itemsById[itemId] = item
                reordered.append(item)
            }

            order.updatedAt = Date()
            try order.update(database)
            return reordered
        }
    }

    public func applyColorAdjustmentsToAllItems(
        orderId: String,
        adjustments: ColorAdjustmentValues
    ) async throws -> [OrderPhotoItem] {
        let clamped = ColorAdjustmentValues(
            brightness: adjustments.brightness,
            contrast: adjustments.contrast,
            temperature: adjustments.temperature,
            colorPreset: adjustments.colorPreset
        )
        return try await database.dbWriter.write { database in
            guard var order = try PrintOrder.fetchOne(database, key: orderId) else {
                throw ShopRepositoryError.orderNotFound(orderId)
            }
            var items = try OrderPhotoItem
                .filter(Column("order_id") == orderId)
                .order(Column("slot_order").asc, Column("id").asc)
                .fetchAll(database)

            for index in items.indices {
                items[index].brightness = clamped.brightness
                items[index].contrast = clamped.contrast
                items[index].temperature = clamped.temperature
                items[index].colorPreset = clamped.colorPreset
                try items[index].update(database)
            }

            order.updatedAt = Date()
            try order.update(database)
            return items
        }
    }

    public func recalculateOrderPricing(orderId: String) async throws -> OrderPricingBreakdown {
        try await database.dbWriter.write { database in
            guard var order = try PrintOrder.fetchOne(database, key: orderId) else {
                throw ShopRepositoryError.orderNotFound(orderId)
            }
            return try Self.computeAndPersistOrderPricing(order: &order, in: database)
        }
    }
}

private extension GRDBShopRepository {
    func normalizeIncomingPhotoItems(
        _ items: [OrderPhotoItem],
        orderId: String,
        existingMaxSlot: Int
    ) -> [OrderPhotoItem] {
        let minIncomingSlot = items.map(\.slotOrder).min() ?? 0
        let hasUniqueIncomingSlots = Set(items.map(\.slotOrder)).count == items.count
        let preserveCallerSlots = hasUniqueIncomingSlots && minIncomingSlot > existingMaxSlot

        return items.enumerated().map { index, item in
            var copy = item
            copy.orderId = orderId
            if !preserveCallerSlots {
                copy.slotOrder = existingMaxSlot + 1 + index
            }
            return copy
        }
    }

    func hasBillableService(
        order: PrintOrder,
        items: [OrderPhotoItem],
        in database: Database
    ) throws -> Bool {
        if order.primaryServiceId != nil || items.contains(where: { $0.serviceItemId != nil }) {
            return true
        }
        let addonCount = try OrderAddonItem
            .filter(Column("order_id") == order.id)
            .fetchCount(database)
        return addonCount > 0
    }
}
