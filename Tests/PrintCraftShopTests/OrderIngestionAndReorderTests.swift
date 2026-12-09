import CryptoKit
import Foundation
@testable import PrintCraftCore
@testable import PrintCraftShop
import Testing

@Test func createOrderAndIngestPhotoItemsPersistsStorageModeAndSlotOrder() async throws {
    let paths = StoragePaths.temporaryFixture()
    defer { try? FileManager.default.removeItem(at: paths.rootDirectory) }
    let repo = GRDBShopRepository(database: try AppDatabase.inMemory(), storagePaths: paths)

    let customer = try await repo.upsertCustomer(.fixture(id: "cust_us1_01", fullName: "Nguyễn Thảo"))
    let created = try await repo.createOrder(
        .fixture(
            orderName: "Đơn 4 bước US1",
            customerId: customer.id,
            paperSize: .a4,
            primaryServiceId: "svc_photo_10x15",
            storageMode: .bookmarkReference
        )
    )
    #expect(created.order.storageMode == .bookmarkReference)
    #expect(created.customer?.id == customer.id)
    #expect(created.items.isEmpty)

    let bookmark = Data("bookmark-token".utf8)
    let firstBatch = [
        OrderPhotoItem.shopFixture(
            id: "item_a",
            orderId: created.order.id,
            sourcePathDisplay: "folder/photo_1.jpg",
            bookmarkData: bookmark,
            quantity: 2,
            slotOrder: 0
        ),
        OrderPhotoItem.shopFixture(
            id: "item_b",
            orderId: created.order.id,
            sourcePathDisplay: "folder/invite.pdf",
            bookmarkData: bookmark,
            sourceKind: .pdfPage,
            pdfPageIndex: 1,
            slotOrder: 1
        )
    ]
    let afterFirst = try await repo.addPhotoItems(orderId: created.order.id, items: firstBatch)
    #expect(afterFirst.items.map(\.id) == ["item_a", "item_b"])
    #expect(afterFirst.items[1].sourceKind == .pdfPage)
    #expect(afterFirst.items[1].pdfPageIndex == 1)
    #expect(afterFirst.order.totalAmountVnd == 9_000)

    let secondBatch = [
        OrderPhotoItem.shopFixture(id: "item_c", orderId: created.order.id, sourcePathDisplay: "folder/p3.jpg")
    ]
    let afterSecond = try await repo.addPhotoItems(orderId: created.order.id, items: secondBatch)
    #expect(afterSecond.items.map(\.id) == ["item_a", "item_b", "item_c"])
    #expect(afterSecond.items.map(\.slotOrder) == [0, 1, 2])
    #expect(try await repo.fetchOrder(id: created.order.id) == afterSecond)

    await #expect(throws: StorageSecurityError.invalidOrderID) {
        _ = try await repo.createOrder(.fixture(id: "../bad_order"))
    }
}

@Test func reorderPhotoSlotsPersistsNewOrderAndRejectsMismatchedIDs() async throws {
    let repo = GRDBShopRepository(database: try AppDatabase.inMemory(), storagePaths: .temporaryFixture())
    let created = try await repo.createOrder(.fixture(orderName: "Hoán đổi ô"))
    let items = [
        OrderPhotoItem.shopFixture(id: "item_1", orderId: created.order.id, sourcePathDisplay: "1.jpg"),
        OrderPhotoItem.shopFixture(id: "item_2", orderId: created.order.id, sourcePathDisplay: "2.jpg"),
        OrderPhotoItem.shopFixture(id: "item_3", orderId: created.order.id, sourcePathDisplay: "3.jpg")
    ]
    _ = try await repo.addPhotoItems(orderId: created.order.id, items: items)

    let reordered = try await repo.reorderPhotoSlots(
        orderId: created.order.id,
        orderedItemIds: ["item_3", "item_1", "item_2"]
    )
    #expect(reordered.map(\.id) == ["item_3", "item_1", "item_2"])
    #expect(reordered.map(\.slotOrder) == [0, 1, 2])
    #expect(try await repo.fetchOrder(id: created.order.id)?.items.map(\.id) == ["item_3", "item_1", "item_2"])

    await #expect(throws: ShopRepositoryError.invalidSlotReorder) {
        _ = try await repo.reorderPhotoSlots(orderId: created.order.id, orderedItemIds: ["item_3", "item_1"])
    }
    await #expect(throws: ShopRepositoryError.invalidSlotReorder) {
        _ = try await repo.reorderPhotoSlots(
            orderId: created.order.id,
            orderedItemIds: ["item_3", "item_1", "item_unknown"]
        )
    }
}

@Test func applyColorAdjustmentsToAllItemsUpdatesMetadataNonDestructively() async throws {
    let tmpDir = FileManager.default.temporaryDirectory
        .appendingPathComponent("PrintCraftColorTest-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmpDir) }

    let sourceFile = tmpDir.appendingPathComponent("original_photo.jpg")
    try Data([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46]).write(to: sourceFile)
    let beforeDigest = SHA256.hash(data: try Data(contentsOf: sourceFile))

    let repo = GRDBShopRepository(database: try AppDatabase.inMemory(), storagePaths: .temporaryFixture())
    let created = try await repo.createOrder(.fixture(orderName: "Chỉnh màu hàng loạt"))
    _ = try await repo.addPhotoItems(
        orderId: created.order.id,
        items: [
            OrderPhotoItem.shopFixture(id: "item_c1", orderId: created.order.id, sourcePathDisplay: sourceFile.path),
            OrderPhotoItem.shopFixture(id: "item_c2", orderId: created.order.id, sourcePathDisplay: sourceFile.path)
        ]
    )

    var adjustments = ColorAdjustmentValues(
        brightness: 18.5,
        contrast: 12.0,
        temperature: -8.0,
        colorPreset: .brightSkin
    )
    adjustments.brightness = 250.0
    let updated = try await repo.applyColorAdjustmentsToAllItems(orderId: created.order.id, adjustments: adjustments)
    #expect(updated.count == 2)
    for item in updated {
        #expect(item.brightness == 100.0)
        #expect(item.contrast == 12.0)
        #expect(item.temperature == -8.0)
        #expect(item.colorPreset == .brightSkin)
    }
    #expect(SHA256.hash(data: try Data(contentsOf: sourceFile)) == beforeDigest)
}

@Test func recalculateOrderPricingAndRecordPaymentSyncCustomerCounters() async throws {
    let repo = GRDBShopRepository(database: try AppDatabase.inMemory(), storagePaths: .temporaryFixture())
    let customer = try await repo.upsertCustomer(.fixture(id: "cust_debt_01", fullName: "Trần Lan"))
    let orderId = "ord_pricing_0001"

    _ = try await repo.createOrder(
        .fixture(
            id: orderId,
            orderName: "Đơn 55 ảnh + Ép plastic",
            customerId: customer.id,
            primaryServiceId: "svc_photo_10x15",
            items: [
                .shopFixture(id: "item_p55", orderId: orderId, serviceItemId: "svc_photo_10x15", quantity: 55),
                .shopFixture(id: "item_gift", orderId: orderId, serviceItemId: "svc_photo_10x15", isGiftBonusSlot: true)
            ],
            addons: [
                OrderAddonItem(
                    id: "addon_ep_55",
                    orderId: orderId,
                    serviceItemId: "svc_ep_plastic",
                    quantity: 55,
                    appliedUnitPriceVnd: 2_000
                )
            ]
        )
    )
    let breakdown = try await repo.recalculateOrderPricing(orderId: orderId)
    #expect(breakdown.totalAmountVnd == 247_500)
    #expect(breakdown.unpaidAmountVnd == 247_500)

    let createdSummary = try await repo.fetchCustomerSummary(id: customer.id)
    #expect(createdSummary?.customer.totalOrdersCount == 1)
    #expect(createdSummary?.customer.totalSpentVnd == 247_500)
    #expect(createdSummary?.customer.outstandingDebtVnd == 247_500)
    #expect(createdSummary?.customer.lastOrderDate != nil)

    let partial = try await repo.recordPayment(orderId: orderId, paidAmountVnd: 100_000)
    #expect(partial.unpaidAmountVnd == 147_500)
    #expect(partial.paymentStatus == .unpaid)
    #expect(try await repo.fetchCustomerSummary(id: customer.id)?.customer.outstandingDebtVnd == 147_500)

    let full = try await repo.recordPayment(orderId: orderId, paidAmountVnd: 300_000)
    #expect(full.paidAmountVnd == 247_500)
    #expect(full.unpaidAmountVnd == 0)
    #expect(full.paymentStatus == .paid)
    #expect(try await repo.fetchCustomerSummary(id: customer.id)?.customer.outstandingDebtVnd == 0)

    await #expect(throws: ShopRepositoryError.invalidPaymentAmount(-1_000)) {
        _ = try await repo.recordPayment(orderId: orderId, paidAmountVnd: -1_000)
    }
}

@Test func createOrderAutoPricingPreservesUpfrontPaidAmountAndDebt() async throws {
    let repo = GRDBShopRepository(database: try AppDatabase.inMemory(), storagePaths: .temporaryFixture())
    let customer = try await repo.upsertCustomer(.fixture(id: "cust_upfront_01", fullName: "Phạm Mai"))
    let orderId = "ord_upfront_0001"

    let created = try await repo.createOrder(
        .fixture(
            id: orderId,
            orderName: "Đặt cọc 30k cho đơn 60k",
            customerId: customer.id,
            paidAmountVnd: 30_000,
            totalAmountVnd: 0,
            primaryServiceId: "svc_photo_10x15",
            items: [.shopFixture(id: "item_u20", orderId: orderId, quantity: 20)]
        )
    )
    #expect(created.order.totalAmountVnd == 60_000)
    #expect(created.order.paidAmountVnd == 30_000)
    #expect(created.order.unpaidAmountVnd == 30_000)
    #expect(created.order.paymentStatus == .unpaid)

    let summary = try await repo.fetchCustomerSummary(id: customer.id)
    #expect(summary?.customer.totalOrdersCount == 1)
    #expect(summary?.customer.totalSpentVnd == 60_000)
    #expect(summary?.customer.outstandingDebtVnd == 30_000)

    let overpaidId = "ord_upfront_0002"
    let overpaid = try await repo.createOrder(
        .fixture(
            id: overpaidId,
            customerId: customer.id,
            paidAmountVnd: 100_000,
            totalAmountVnd: 0,
            primaryServiceId: "svc_photo_10x15",
            items: [.shopFixture(id: "item_u10", orderId: overpaidId, quantity: 10)]
        )
    )
    #expect(overpaid.order.totalAmountVnd == 30_000)
    #expect(overpaid.order.paidAmountVnd == 30_000)
    #expect(overpaid.order.unpaidAmountVnd == 0)
    #expect(overpaid.order.paymentStatus == .paid)
}

@Test func kanbanFilterHandlesUnpaidSearchKindCustomerAndBatchRuns() async throws {
    let repo = GRDBShopRepository(database: try AppDatabase.inMemory(), storagePaths: .temporaryFixture())
    let customerA = try await repo.upsertCustomer(.fixture(id: "cust_kanban_a", fullName: "Hoàng Nam"))
    let customerB = try await repo.upsertCustomer(.fixture(id: "cust_kanban_b", fullName: "Minh Chi"))

    let unpaid = try await repo.createOrder(
        .fixture(
            id: "ord_unpaid_0001",
            orderName: "Đơn nợ tiền",
            customerId: customerA.id,
            status: .inProgress,
            paidAmountVnd: 10_000,
            totalAmountVnd: 50_000
        )
    )
    _ = try await repo.createOrder(
        .fixture(
            id: "ord_3d_00000001",
            orderName: "Đơn 3D đã trả",
            orderKind: .model3D,
            customerId: customerA.id,
            status: .new,
            paidAmountVnd: 30_000,
            totalAmountVnd: 30_000
        )
    )
    _ = try await repo.createOrder(
        .fixture(
            id: "ord_cust_b_0001",
            orderName: "Đơn khách B",
            customerId: customerB.id,
            status: .printed,
            paidAmountVnd: 40_000,
            totalAmountVnd: 40_000
        )
    )
    _ = try await repo.createOrder(
        .fixture(id: "ord_kanban_batch", orderName: "Gom nội bộ", layoutMode: .batch, isInternalBatchRun: true)
    )

    let unpaidOnly = try await repo.fetchKanbanOrders(filter: KanbanFilter(onlyUnpaid: true))
    #expect(unpaidOnly[.inProgress]?.map(\.order.id) == [unpaid.order.id])
    #expect(unpaidOnly[.new]?.isEmpty == true)

    let excludeBatch = try await repo.fetchKanbanOrders(filter: KanbanFilter(includeInternalBatchRuns: false))
    #expect(excludeBatch[.new]?.map(\.order.id) == ["ord_3d_00000001"])

    let includeBatch = try await repo.fetchKanbanOrders(filter: KanbanFilter(includeInternalBatchRuns: true))
    #expect(includeBatch[.new]?.count == 2)

    let only3D = try await repo.fetchKanbanOrders(filter: KanbanFilter(orderKind: .model3D))
    #expect(only3D[.new]?.map(\.order.id) == ["ord_3d_00000001"])

    let onlyCustomerB = try await repo.fetchKanbanOrders(filter: KanbanFilter(customerId: customerB.id))
    #expect(onlyCustomerB[.printed]?.map(\.order.id) == ["ord_cust_b_0001"])

    let bySearch = try await repo.fetchKanbanOrders(filter: KanbanFilter(searchText: "Hoàng Nam"))
    #expect(bySearch[.new]?.count == 1)
    #expect(bySearch[.inProgress]?.count == 1)
}

@Test func markOriginOrdersPrintedTransitionsPendingOriginsOnly() async throws {
    let repo = GRDBShopRepository(database: try AppDatabase.inMemory(), storagePaths: .temporaryFixture())
    let customer = try await repo.upsertCustomer(.fixture(id: "cust_batch_01", fullName: "Minh Tú"))

    let orderNew = try await repo.createOrder(
        .fixture(id: "ord_orig_000001", customerId: customer.id, status: .new, totalAmountVnd: 20_000)
    )
    let orderProgress = try await repo.createOrder(
        .fixture(id: "ord_orig_000002", customerId: customer.id, status: .inProgress, totalAmountVnd: 20_000)
    )
    let orderDelivered = try await repo.createOrder(
        .fixture(id: "ord_orig_000003", customerId: customer.id, status: .delivered, totalAmountVnd: 20_000)
    )

    let batchId = "ord_batch_00001"
    let batchAgg = try await repo.createOrder(
        .fixture(
            id: batchId,
            orderName: "Gom in cuối ca",
            customerId: customer.id,
            paidAmountVnd: 99_000,
            totalAmountVnd: 99_000,
            layoutMode: .batch,
            isInternalBatchRun: true,
            items: [
                .shopFixture(id: "item_b1", orderId: batchId, sourceOriginOrderId: orderNew.order.id),
                .shopFixture(id: "item_b2", orderId: batchId, sourceOriginOrderId: orderProgress.order.id),
                .shopFixture(id: "item_b3", orderId: batchId, sourceOriginOrderId: orderDelivered.order.id)
            ]
        )
    )
    #expect(batchAgg.order.customerId == nil)
    #expect(batchAgg.order.totalAmountVnd == 0)
    #expect(batchAgg.order.paidAmountVnd == 0)

    let marked = try await repo.markOriginOrdersPrinted(batchOrderId: batchId)
    let statusById = Dictionary(uniqueKeysWithValues: marked.map { ($0.id, $0.status) })
    #expect(statusById[orderNew.order.id] == .printed)
    #expect(statusById[orderProgress.order.id] == .printed)
    #expect(statusById[orderDelivered.order.id] == .delivered)
}

@Test func savePhotoItemsPersistsCropFrameSizeAndSurvivesBatchColorApply() async throws {
    let repo = GRDBShopRepository(database: try AppDatabase.inMemory(), storagePaths: .temporaryFixture())
    let orderId = "ord_save_items_01"
    var item = OrderPhotoItem.shopFixture(id: "item_save_01", orderId: orderId)
    item.photoWidthMm = 60.0
    item.photoHeightMm = 90.0
    _ = try await repo.createOrder(
        .fixture(id: orderId, primaryServiceId: "svc_photo_10x15", items: [item])
    )

    item.cropX = 0.25
    item.cropY = 0.75
    item.cropZoom = 1.6
    item.photoWidthMm = 100.0
    item.photoHeightMm = 150.0
    item.borderStyle = .thickBase
    item.frameStyleId = "tpl_xmas_snow_ice"
    item.aiEnhanced = true
    item.aiEnhancementModel = .seedVR23BInt8

    var giftItem = OrderPhotoItem.shopFixture(
        id: "item_gift_saved",
        orderId: orderId,
        isGiftBonusSlot: true,
        slotOrder: 1
    )
    giftItem.frameStyleId = "tpl_xmas_snow_ice"

    let saved = try await repo.savePhotoItems(orderId: orderId, items: [item, giftItem])
    #expect(saved.items.count == 2)

    let recolored = try await repo.applyColorAdjustmentsToAllItems(
        orderId: orderId,
        adjustments: ColorAdjustmentValues(brightness: 12.0, contrast: 8.0, temperature: -4.0, colorPreset: .brightSkin)
    )
    let persisted = try #require(recolored.first(where: { $0.id == item.id }))
    #expect(abs(persisted.cropX - 0.25) < 1e-6)
    #expect(abs(persisted.cropY - 0.75) < 1e-6)
    #expect(abs(persisted.cropZoom - 1.6) < 1e-6)
    #expect(abs(persisted.photoWidthMm - 100.0) < 1e-6)
    #expect(abs(persisted.photoHeightMm - 150.0) < 1e-6)
    #expect(persisted.borderStyle == .thickBase)
    #expect(persisted.frameStyleId == "tpl_xmas_snow_ice")
    #expect(persisted.aiEnhanced)
    #expect(persisted.brightness == 12.0)
    #expect(persisted.colorPreset == .brightSkin)
    #expect(recolored.contains(where: { $0.id == giftItem.id && $0.isGiftBonusSlot }))
}

@Test func updateOrderPersistsLayoutAndAddonsSurviveCloneAndReopen() async throws {
    let repo = GRDBShopRepository(database: try AppDatabase.inMemory(), storagePaths: .temporaryFixture())
    let customer = try await repo.upsertCustomer(.fixture(id: "cust_update_01", fullName: "Thanh Hà"))
    let orderId = "ord_update_layout_01"
    var item = OrderPhotoItem.shopFixture(id: "item_upd_01", orderId: orderId, quantity: 10)
    item.photoWidthMm = 100.0
    item.photoHeightMm = 150.0
    let created = try await repo.createOrder(
        .fixture(id: orderId, customerId: customer.id, primaryServiceId: "svc_photo_10x15", items: [item])
    )
    var updatedDraft = created.order
    updatedDraft.paperSize = .custom
    updatedDraft.customPaperWidthMm = 130.0
    updatedDraft.customPaperHeightMm = 190.0
    updatedDraft.layoutMode = .multiSize
    updatedDraft.cutLineStyle = .fullThroughLines
    updatedDraft.templateId = "tpl_xmas_snow_ice"
    updatedDraft.presetId = "preset_a4_grid_6x9"
    updatedDraft.targetPrinterId = nil
    updatedDraft.applyPrinterCalibrationToPdf = true
    _ = try await repo.updateOrder(updatedDraft)

    let epPlastic = OrderAddonItem(
        id: "addon_ep_upd_01", orderId: orderId, serviceItemId: "svc_ep_plastic",
        quantity: 10, appliedUnitPriceVnd: 2_000
    )
    let withAddons = try await repo.saveOrderAddons(orderId: orderId, addons: [epPlastic])
    #expect(withAddons.order.paperSize == .custom)
    #expect(withAddons.order.customPaperWidthMm == 130.0)
    #expect(withAddons.order.cutLineStyle == .fullThroughLines)
    #expect(withAddons.order.templateId == "tpl_xmas_snow_ice")
    #expect(withAddons.order.applyPrinterCalibrationToPdf)
    #expect(withAddons.order.totalAmountVnd == 50_000)

    let cloned = try await repo.cloneOrder(sourceOrderId: orderId, newOrderName: "In lại")
    #expect(cloned.order.paperSize == .custom)
    #expect(cloned.order.customPaperWidthMm == 130.0)
    #expect(cloned.order.cutLineStyle == .fullThroughLines)
    #expect(cloned.order.templateId == "tpl_xmas_snow_ice")
    #expect(cloned.order.applyPrinterCalibrationToPdf)
}
