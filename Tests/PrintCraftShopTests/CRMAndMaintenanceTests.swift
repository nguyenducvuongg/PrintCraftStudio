import Foundation
import GRDB
@testable import PrintCraftCore
@testable import PrintCraftShop
import Testing

@Test func fts5CustomerSearchUnder100MsOn2000Customers() async throws {
    let db = try AppDatabase.inMemory()
    let repo = GRDBShopRepository(database: db, storagePaths: .temporaryFixture())
    for i in 0..<2000 {
        _ = try await repo.upsertCustomer(
            .fixture(
                id: "cust_\(i)",
                fullName: "Khach \(i)",
                phone: "090\(String(format: "%07d", i))",
                zalo: "Zalo_\(i)"
            )
        )
    }
    let clock = ContinuousClock()
    var found: [Customer] = []
    let elapsed = try await clock.measure {
        found = try await repo.searchCustomers(query: "Zalo_1988", limit: 20)
    }
    #expect(found.contains { $0.zaloAccount == "Zalo_1988" })
    #expect(elapsed < .milliseconds(100))
}

@Test func fts5SearchHandlesVietnameseDiacriticsSpecialCharactersAndEmptyQuery() async throws {
    let db = try AppDatabase.inMemory()
    let repo = GRDBShopRepository(database: db, storagePaths: .temporaryFixture())
    let baseDate = Date(timeIntervalSince1970: 1_765_000_000)

    _ = try await repo.upsertCustomer(
        .fixture(
            id: "cust_vn_1",
            fullName: "Nguyễn Minh Anh",
            phone: "0901-234-567",
            zalo: "Zalo_MinhAnh",
            notes: "Thích viền Polaroid",
            updatedAt: baseDate
        )
    )
    _ = try await repo.upsertCustomer(
        .fixture(
            id: "cust_vn_2",
            fullName: "Trần Quốc Bảo",
            phone: "0988777666",
            zalo: "Bao_VIP*99",
            updatedAt: baseDate.addingTimeInterval(60)
        )
    )

    #expect((try await repo.searchCustomers(query: "Nguyen\0Minh", limit: 10)).map(\.id) == ["cust_vn_1"])
    #expect((try await repo.searchCustomers(query: "\"Bao_VIP*99\" - () : ^", limit: 10)).map(\.id) == ["cust_vn_2"])
    #expect((try await repo.searchCustomers(query: "OR AND NOT NEAR", limit: 10)).isEmpty)
    #expect((try await repo.searchCustomers(query: "*** --- () :", limit: 10)).isEmpty)
    #expect((try await repo.searchCustomers(query: "   ", limit: 10)).map(\.id) == ["cust_vn_2", "cust_vn_1"])
    #expect(try await repo.fetchCustomerSummary(id: "cust_missing") == nil)
}

@Test func cloneOrderAndBackupAndPurgePreserveCRMHistory() async throws {
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: tmp) }
    let paths = StoragePaths(rootDirectory: tmp)
    let db = try AppDatabase(path: paths.dbFileURL.path)
    let repo = GRDBShopRepository(database: db, storagePaths: paths)

    let cust = try await repo.upsertCustomer(.fixture(id: "cust_vip", fullName: "Minh Anh"))
    let agg = try await repo.createOrder(
        .fixture(
            customerId: cust.id,
            paidAmountVnd: 30_000,
            totalAmountVnd: 50_000,
            paperSize: .a4,
            primaryServiceId: "svc_photo_10x15",
            presetId: "preset_a4_grid_6x9",
            templateId: "tpl_xmas_snow_ice",
            storageMode: .archivedCopy
        )
    )
    let orderDir = try IDValidator.safeChildURL(parent: paths.orders2DDir, childName: agg.order.id)
    try FileManager.default.createDirectory(at: orderDir, withIntermediateDirectories: true)
    try Data(repeating: 0xAB, count: 4096).write(to: orderDir.appendingPathComponent("output.pdf"))
    _ = try await repo.updateOrderStatus(orderId: agg.order.id, to: .delivered)

    let cloned = try await repo.cloneOrder(sourceOrderId: agg.order.id, newOrderName: nil)
    #expect(cloned.order.paperSize == .a4)
    #expect(cloned.order.status == .new)
    #expect(cloned.order.paidAmountVnd == 0)
    #expect(cloned.order.storageMode == .archivedCopy)
    #expect(cloned.order.primaryServiceId == "svc_photo_10x15")
    #expect(cloned.items.isEmpty)

    let backupSvc = SQLiteBackupService(database: db, backupsDir: paths.backupsDir)
    var latestBackup: URL?
    for _ in 0..<16 {
        latestBackup = try await backupSvc.performSafeBackup(keepLastCount: 14)
    }
    let backups = try FileManager.default.contentsOfDirectory(at: paths.backupsDir, includingPropertiesForKeys: nil)
    #expect(backups.count == 14)
    if let latestBackup {
        let restored = GRDBShopRepository(database: try AppDatabase(path: latestBackup.path), storagePaths: paths)
        #expect(try await restored.fetchCustomerSummary(id: cust.id)?.customer.totalOrdersCount == 2)
    }

    let purgeSvc = DeliveredOrderPurgeService(database: db, storagePaths: paths)
    let report = try await purgeSvc.purgeDeliveredOrderArtifacts(olderThanDays: 0)
    #expect(report.purgedOrderIds == [agg.order.id])
    #expect(report.freedBytes >= 4096)
    #expect(!FileManager.default.fileExists(atPath: orderDir.path))

    let reloaded = try await repo.fetchCustomerSummary(id: cust.id)
    #expect(reloaded?.customer.totalOrdersCount == 2)
    #expect(reloaded?.customer.totalSpentVnd == 50_000)
    #expect(reloaded?.customer.outstandingDebtVnd == 20_000)
}

@Test func deliveredOrderPurgeRespectsAgeCutoffAndEnforcesIDValidatorBoundary() async throws {
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: tmp) }
    let paths = StoragePaths(rootDirectory: tmp)
    try paths.ensureDirectoriesExist()
    let db = try AppDatabase(path: paths.dbFileURL.path)
    let repo = GRDBShopRepository(database: db, storagePaths: paths)

    let freshDelivered = try await repo.createOrder(.fixture(id: "ord_fresh_00001", status: .delivered))
    let freshDir = try IDValidator.safeChildURL(parent: paths.orders2DDir, childName: freshDelivered.order.id)
    try FileManager.default.createDirectory(at: freshDir, withIntermediateDirectories: true)
    try Data("keep".utf8).write(to: freshDir.appendingPathComponent("render.pdf"))

    let recentReport = try await repo.purgeDeliveredOrderArtifacts(olderThanDays: 14)
    #expect(recentReport.purgedOrderIds.isEmpty)
    #expect(FileManager.default.fileExists(atPath: freshDir.path))

    let oldDate = Date().addingTimeInterval(-15 * 86_400)
    try await db.dbWriter.write { database in
        try database.execute(
            sql: "UPDATE print_orders SET updated_at = ? WHERE id = ?",
            arguments: [oldDate, freshDelivered.order.id]
        )
    }
    let expiredReport = try await repo.purgeDeliveredOrderArtifacts(olderThanDays: 14)
    #expect(expiredReport.purgedOrderIds == [freshDelivered.order.id])
    #expect(!FileManager.default.fileExists(atPath: freshDir.path))

    try await db.dbWriter.write { database in
        try database.execute(
            sql: """
            INSERT INTO print_orders (id, order_code, order_name, status, created_at, updated_at)
            VALUES ('../escape', 'ORD-EVIL', 'Evil', 'delivered', ?, ?)
            """,
            arguments: [oldDate, oldDate]
        )
    }
    await #expect(throws: StorageSecurityError.self) {
        _ = try await repo.purgeDeliveredOrderArtifacts(olderThanDays: 0)
    }
}

@Test func upsertCustomerPreservesTransactionalCountersWhenEditingProfile() async throws {
    let repo = GRDBShopRepository(database: try AppDatabase.inMemory(), storagePaths: .temporaryFixture())
    _ = try await repo.upsertCustomer(.fixture(id: "cust_edit_01", fullName: "Lê Hà", phone: "0901112222"))
    _ = try await repo.createOrder(
        .fixture(customerId: "cust_edit_01", paidAmountVnd: 30_000, totalAmountVnd: 80_000)
    )

    let edited = try await repo.upsertCustomer(
        .fixture(id: "cust_edit_01", fullName: "Lê Hà Mới", phone: "0999888777", notes: "Đổi SĐT")
    )
    #expect(edited.fullName == "Lê Hà Mới")
    #expect(edited.phone == "0999888777")
    #expect(edited.notes == "Đổi SĐT")
    #expect(edited.totalOrdersCount == 1)
    #expect(edited.totalSpentVnd == 80_000)
    #expect(edited.outstandingDebtVnd == 50_000)
    #expect(edited.lastOrderDate != nil)

    let reloaded = try await repo.fetchCustomerSummary(id: "cust_edit_01")
    #expect(reloaded?.customer.totalOrdersCount == 1)
    #expect(reloaded?.customer.outstandingDebtVnd == 50_000)
}

@Test func updateOrderStatusClearsPurgedAtWhenMovingDeliveredOrderBackToKanban() async throws {
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: tmp) }
    let paths = StoragePaths(rootDirectory: tmp)
    let db = try AppDatabase(path: paths.dbFileURL.path)
    let repo = GRDBShopRepository(database: db, storagePaths: paths)

    let order = try await repo.createOrder(.fixture(id: "ord_reopen_001", status: .delivered))
    let orderDir = try IDValidator.safeChildURL(parent: paths.orders2DDir, childName: order.order.id)
    try FileManager.default.createDirectory(at: orderDir, withIntermediateDirectories: true)
    try Data("first".utf8).write(to: orderDir.appendingPathComponent("first.pdf"))

    let firstPurge = try await repo.purgeDeliveredOrderArtifacts(olderThanDays: 0)
    #expect(firstPurge.purgedOrderIds == [order.order.id])
    #expect(try await repo.fetchOrder(id: order.order.id)?.order.purgedAt != nil)

    let reopened = try await repo.updateOrderStatus(orderId: order.order.id, to: .printed)
    #expect(reopened.status == .printed)
    #expect(reopened.purgedAt == nil)

    try FileManager.default.createDirectory(at: orderDir, withIntermediateDirectories: true)
    try Data("reprint".utf8).write(to: orderDir.appendingPathComponent("reprint.pdf"))
    _ = try await repo.updateOrderStatus(orderId: order.order.id, to: .delivered)

    let secondPurge = try await repo.purgeDeliveredOrderArtifacts(olderThanDays: 0)
    #expect(secondPurge.purgedOrderIds == [order.order.id])
    #expect(!FileManager.default.fileExists(atPath: orderDir.path))
    #expect(try await repo.fetchOrder(id: order.order.id)?.order.purgedAt != nil)
}

@Test func catalogServicesAndPresetsWithCutLinesRoundTrip() async throws {
    let repo = GRDBShopRepository(database: try AppDatabase.inMemory(), storagePaths: .temporaryFixture())

    let services2D = try await repo.listServices(kind: .photo2D)
    #expect(services2D.count >= 5)
    let customService = ServiceItem(
        id: "svc_custom_6x9_matte",
        name: "In 6x9 lụa",
        applicableKind: .photo2D,
        pricingUnit: .perPhoto,
        unitPriceVnd: 4_500
    )
    _ = try await repo.upsertService(customService)
    #expect(try await repo.listServices(kind: .photo2D).contains(customService))

    let customPreset = PrintPreset(
        id: "preset_custom_130x190",
        presetName: "Lomo 63x88 trên 130x190",
        paperSize: .custom,
        customPaperWidthMm: 130.0,
        customPaperHeightMm: 190.0,
        photoWidthMm: 63.0,
        photoHeightMm: 88.0,
        gapBetweenPhotosMm: 2.0,
        marginTopMm: 4.0,
        marginBottomMm: 4.0,
        marginLeftMm: 4.0,
        marginRightMm: 4.0,
        bleedMarginMm: 1.0,
        borderType: .thin,
        cornerRadiusMm: 3.0,
        hasCutLines: true,
        cutLineStyle: .fullThroughLines,
        cutLineThicknessPt: 0.4,
        cutLineContrastMode: .highContrastDualTone,
        manualCutOptimization: true,
        showMarginCutLabels: true
    )
    _ = try await repo.upsertPreset(customPreset)
    #expect(try await repo.listPresets().contains(customPreset))
}

@Test func catalogTemplatesAndPrintersRoundTrip() async throws {
    let repo = GRDBShopRepository(database: try AppDatabase.inMemory(), storagePaths: .temporaryFixture())

    let xmasTemplates = try await repo.listTemplates(category: .seasonal, season: .christmas)
    #expect(xmasTemplates.count == 20)
    #expect(xmasTemplates.first?.templateName == "Trắng tuyết xanh băng")

    let printer = PrinterConfiguration(
        id: "printer_canon_g670",
        printerName: "Canon PIXMA G670",
        driverName: "CANON_G670",
        outputColorSpace: .cmyk,
        offsetTopMm: 0.5,
        offsetBottomMm: -0.5,
        offsetLeftMm: 1.0,
        offsetRightMm: -1.0,
        defaultResolutionDpi: 600,
        supportedPaperSizes: [.a4, .a5, .p10x15]
    )
    _ = try await repo.upsertPrinter(printer)
    #expect(try await repo.listPrinters() == [printer])
}
