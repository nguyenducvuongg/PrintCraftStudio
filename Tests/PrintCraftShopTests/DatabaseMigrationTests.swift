import Foundation
import GRDB
@testable import PrintCraftCore
@testable import PrintCraftShop
import Testing

@Test func migrationsAndSeedDataPopulate5Services4PresetsAnd50SeasonalFrames() async throws {
    let db = try AppDatabase.inMemory()
    let counts = try await db.dbWriter.read { database in
        let svc = try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM service_items") ?? 0
        let preset = try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM print_presets") ?? 0
        let seasonal = try Int.fetchOne(
            database,
            sql: "SELECT COUNT(*) FROM print_templates WHERE category = 'seasonal'"
        ) ?? 0
        let flagship = try String.fetchAll(
            database,
            sql: "SELECT template_name FROM print_templates WHERE season_type = 'christmas'"
        )
        return (svc, preset, seasonal, flagship)
    }
    #expect(counts.0 >= 5)
    #expect(counts.1 >= 4)
    #expect(counts.2 == 50)
    #expect(counts.3.contains("Trắng tuyết xanh băng"))
    #expect(counts.3.contains("Be cây thông xanh lá nhạt"))
    #expect(counts.3.contains("Kem chấm vàng lấp lánh"))
    #expect(counts.3.contains("Trắng ô kẻ đỏ mảnh"))
    #expect(counts.3.contains("Be sao vàng"))
    #expect(counts.3.contains("Trắng kẹo gậy"))
    #expect(counts.3.contains("Linen hộp quà kraft"))
    #expect(counts.3.contains("Trắng sọc xanh thông"))
}

@Test func fileBackedDatabaseUsesWalModeForeignKeysAndIdempotentReopen() async throws {
    let tempDir = FileManager.default.temporaryDirectory
        .appendingPathComponent("printcraft-db-\(UUID().uuidString)", isDirectory: true)
    defer { try? FileManager.default.removeItem(at: tempDir) }
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    let dbPath = tempDir.appendingPathComponent("studio.sqlite").path

    do {
        let db = try AppDatabase(path: dbPath)
        let checks = try await db.dbWriter.read { database in
            let journalMode = try String.fetchOne(database, sql: "PRAGMA journal_mode")
            let foreignKeys = try Int.fetchOne(database, sql: "PRAGMA foreign_keys")
            let tables = try String.fetchAll(
                database,
                sql: "SELECT name FROM sqlite_master WHERE type IN ('table', 'view')"
            )
            let specializedCount = try Int.fetchOne(
                database,
                sql: """
                SELECT COUNT(*) FROM print_templates
                WHERE category IN ('identity_card', 'polaroid', 'photobooth')
                """
            ) ?? 0
            let aiModelsCount = try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM installed_ai_models") ?? 0
            return (journalMode, foreignKeys, tables, specializedCount, aiModelsCount)
        }

        #expect(checks.0?.lowercased() == "wal")
        #expect(checks.1 == 1)
        let expectedTables = [
            "customers", "customers_fts", "print_orders", "order_photo_items",
            "service_items", "order_addon_items", "print_presets",
            "printer_configurations", "print_templates", "installed_ai_models",
            "order_3d_metadata"
        ]
        for tableName in expectedTables {
            #expect(checks.2.contains(tableName))
        }
        #expect(checks.3 == 3)
        #expect(checks.4 >= 5)
    }

    let reopened = try AppDatabase(path: dbPath)
    let reopenedCounts = try await reopened.dbWriter.read { database in
        let svc = try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM service_items") ?? 0
        let preset = try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM print_presets") ?? 0
        let seasonal = try Int.fetchOne(
            database,
            sql: "SELECT COUNT(*) FROM print_templates WHERE category = 'seasonal'"
        ) ?? 0
        return (svc, preset, seasonal)
    }
    #expect(reopenedCounts.0 == 5)
    #expect(reopenedCounts.1 == 4)
    #expect(reopenedCounts.2 == 50)
}

@Test func customersFtsTriggersSyncInsertUpdateDeleteAndDiacritics() async throws {
    let db = try AppDatabase.inMemory()
    let customer = Customer(
        id: "cust_fts_001",
        fullName: "Nguyễn Minh Anh",
        phone: "0901234567",
        zaloAccount: "ZaloMinhAnh",
        notes: "Khách VIP in 6x9"
    )
    try await db.dbWriter.write { database in
        try customer.insert(database)
    }

    let matched = try await db.dbWriter.read { database in
        let byAscii = try ftsCustomerIds(matching: "Nguyen", in: database)
        let byZalo = try ftsCustomerIds(matching: "ZaloMinhAnh", in: database)
        return (byAscii, byZalo)
    }
    #expect(matched.0 == ["cust_fts_001"])
    #expect(matched.1 == ["cust_fts_001"])

    var mutableCustomer = customer
    mutableCustomer.fullName = "Trần Hoàng Nam"
    mutableCustomer.zaloAccount = "ZaloHoangNam"
    let updatedCustomer = mutableCustomer
    try await db.dbWriter.write { database in
        try updatedCustomer.update(database)
    }

    let afterUpdate = try await db.dbWriter.read { database in
        let oldMatch = try ftsCustomerIds(matching: "ZaloMinhAnh", in: database)
        let newMatch = try ftsCustomerIds(matching: "Hoang", in: database)
        return (oldMatch, newMatch)
    }
    #expect(afterUpdate.0.isEmpty)
    #expect(afterUpdate.1 == ["cust_fts_001"])

    try await db.dbWriter.write { database in
        _ = try Customer.deleteOne(database, key: "cust_fts_001")
    }
    let afterDelete = try await db.dbWriter.read { database in
        try ftsCustomerIds(matching: "Hoang", in: database)
    }
    #expect(afterDelete.isEmpty)
}

@Test func seedCatalogContainsExactServicesAndPresetsWithCutLineSettings() async throws {
    let db = try AppDatabase.inMemory()
    let catalog = try await db.dbWriter.read { database in
        let services = try ServiceItem.fetchAll(database)
        let presets = try PrintPreset.fetchAll(database)
        let models = try InstalledAIModel.fetchAll(database)
        return (services, presets, models)
    }

    let byServiceId = Dictionary(uniqueKeysWithValues: catalog.0.map { ($0.id, $0) })
    #expect(byServiceId["svc_photo_10x15"]?.unitPriceVnd == 3_000)
    #expect(byServiceId["svc_photo_10x15"]?.tieredPriceThreshold == 50)
    #expect(byServiceId["svc_photo_10x15"]?.tieredUnitPriceVnd == 2_500)
    #expect(byServiceId["svc_id_3x4"]?.pricingUnit == .perSet)
    #expect(byServiceId["svc_id_3x4"]?.defaultQuantityPerSet == 6)
    #expect(byServiceId["svc_polaroid_mini_54x86"]?.defaultPhotoWidthMm == 54.0)
    #expect(byServiceId["svc_polaroid_6x9"]?.defaultPhotoHeightMm == 90.0)
    #expect(byServiceId["svc_ep_plastic"]?.isAddon == true)

    let byPresetId = Dictionary(uniqueKeysWithValues: catalog.1.map { ($0.id, $0) })
    #expect(byPresetId["preset_a4_grid_6x9"]?.presetName == "A4 Lưới 6x9")
    #expect(byPresetId["preset_id_3x4_a4_max_49"]?.cutLineStyle == .sharedCutLines)
    #expect(byPresetId["preset_id_3x4_a4_max_49"]?.manualCutOptimization == true)
    #expect(byPresetId["preset_id_3x4_a4_max_49"]?.showMarginCutLabels == true)
    #expect(byPresetId["preset_id_3x4_a4_safe_36"]?.cutLineStyle == .marginTicks)
    #expect(byPresetId["preset_polaroid_mini_a4_10"]?.borderType == .thickBase)

    let modelIds = Set(catalog.2.map(\.modelId))
    #expect(modelIds.contains("seedvr2-3b-mlx-int8"))
    #expect(modelIds.contains("real-esrgan-x4-coreml"))
    #expect(modelIds.contains("hunyuan3d-2mini-turbo"))
}

@Test func foreignKeysAndRecordRoundTripsEnforceRelationalIntegrity() async throws {
    let db = try AppDatabase.inMemory()
    let fkEnabled = try await db.dbWriter.read { database in
        try Int.fetchOne(database, sql: "PRAGMA foreign_keys")
    }
    #expect(fkEnabled == 1)

    await #expect(throws: Error.self) {
        try await db.dbWriter.write { database in
            let orphanItem = OrderPhotoItem(
                id: "item_orphan_01",
                orderId: "ord_missing_9999",
                sourcePathDisplay: "photo.jpg",
                pixelWidth: 1200,
                pixelHeight: 1800
            )
            try orphanItem.insert(database)
        }
    }

    let printer = PrinterConfiguration(
        id: "printer_epson_l8050",
        printerName: "Epson L8050",
        driverName: "EPSON_L8050",
        iccProfileRelPath: "profiles/icc/epson_glossy.icc",
        outputColorSpace: .srgb,
        offsetTopMm: 0.5,
        offsetBottomMm: -0.5,
        offsetLeftMm: 1.0,
        offsetRightMm: -1.0,
        defaultResolutionDpi: 600,
        supportedPaperSizes: [.a4, .p10x15]
    )
    let fixedDate = Date(timeIntervalSince1970: 1_765_000_000)
    let customer = Customer(
        id: "cust_roundtrip_01",
        fullName: "Lê Thu Hà",
        phone: "0912345678",
        customerSince: fixedDate,
        updatedAt: fixedDate
    )
    let order = PrintOrder(
        id: "ord_roundtrip_01",
        orderCode: "ORD-20261205-100",
        orderName: "Đơn test roundtrip",
        orderKind: .mixed,
        customerId: customer.id,
        status: .inProgress,
        totalAmountVnd: 50_000,
        paidAmountVnd: 20_000,
        cutLineStyle: .fullThroughLines,
        cutLineThicknessPt: 0.5,
        cutLineContrastMode: .highContrastDualTone,
        manualCutOptimization: true,
        showMarginCutLabels: true,
        primaryServiceId: "svc_photo_10x15",
        presetId: "preset_a4_grid_6x9",
        templateId: "tpl_xmas_snow_ice",
        targetPrinterId: printer.id,
        createdAt: fixedDate,
        updatedAt: fixedDate
    )
    let photoItem = OrderPhotoItem(
        id: "item_roundtrip_01",
        orderId: order.id,
        serviceItemId: "svc_photo_10x15",
        sourcePathDisplay: "christmas.jpg",
        pixelWidth: 2400,
        pixelHeight: 3600,
        photoWidthMm: 100.0,
        photoHeightMm: 150.0,
        frameStyleId: "tpl_xmas_snow_ice"
    )
    let addon = OrderAddonItem(
        id: "addon_roundtrip_01",
        orderId: order.id,
        serviceItemId: "svc_ep_plastic",
        quantity: 2,
        appliedUnitPriceVnd: 2_000
    )
    let metadata3D = Order3DMetadata(
        orderId: order.id,
        projectRefId: "proj_0001",
        modelEngineId: "hunyuan3d-2mini-turbo",
        targetHeightMm: 120.0,
        estimatedVolumeCm3: 45.5,
        partCount: 2,
        connectorToleranceMm: 0.2
    )

    try await db.dbWriter.write { database in
        try printer.insert(database)
        try customer.insert(database)
        try order.insert(database)
        try photoItem.insert(database)
        try addon.insert(database)
        try metadata3D.insert(database)
    }

    let fetched = try await db.dbWriter.read { database in
        (
            try Customer.fetchOne(database, key: customer.id),
            try PrinterConfiguration.fetchOne(database, key: printer.id),
            try PrintOrder.fetchOne(database, key: order.id),
            try OrderPhotoItem.fetchOne(database, key: photoItem.id),
            try OrderAddonItem.fetchOne(database, key: addon.id),
            try Order3DMetadata.fetchOne(database, key: order.id)
        )
    }
    #expect(fetched.0 == customer)
    #expect(fetched.1 == printer)
    #expect(fetched.2 == order)
    #expect(fetched.3 == photoItem)
    #expect(fetched.4 == addon)
    #expect(fetched.5 == metadata3D)

    await #expect(throws: Error.self) {
        try await db.dbWriter.write { database in
            _ = try ServiceItem.deleteOne(database, key: "svc_ep_plastic")
        }
    }

    try await db.dbWriter.write { database in
        _ = try Customer.deleteOne(database, key: customer.id)
    }
    let orderAfterCustomerDelete = try await db.dbWriter.read { database in
        try PrintOrder.fetchOne(database, key: order.id)
    }
    #expect(orderAfterCustomerDelete?.customerId == nil)

    try await db.dbWriter.write { database in
        _ = try PrintOrder.deleteOne(database, key: order.id)
    }
    let childrenAfterOrderDelete = try await db.dbWriter.read { database in
        let photoCount = try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM order_photo_items") ?? -1
        let addonCount = try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM order_addon_items") ?? -1
        let meta3DCount = try Int.fetchOne(database, sql: "SELECT COUNT(*) FROM order_3d_metadata") ?? -1
        return (photoCount, addonCount, meta3DCount)
    }
    #expect(childrenAfterOrderDelete == (0, 0, 0))
}

private func ftsCustomerIds(matching query: String, in database: Database) throws -> [String] {
    try String.fetchAll(
        database,
        sql: """
        SELECT c.id FROM customers c
        JOIN customers_fts fts ON c.rowid = fts.rowid
        WHERE customers_fts MATCH ?
        """,
        arguments: [query]
    )
}
