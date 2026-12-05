import Foundation
@testable import PrintCraftCore
@testable import PrintCraftShop

extension StoragePaths {
    static func temporaryFixture() -> StoragePaths {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("PrintCraftShopFixture-\(UUID().uuidString)", isDirectory: true)
        return StoragePaths(rootDirectory: root)
    }
}

extension Customer {
    static func fixture(
        id: String = "cust_\(UUID().uuidString.lowercased())",
        fullName: String = "Khách Test",
        phone: String = "0901234567",
        zalo: String? = nil,
        notes: String? = nil,
        updatedAt: Date = Date()
    ) -> Customer {
        Customer(
            id: id,
            fullName: fullName,
            phone: phone,
            zaloAccount: zalo,
            notes: notes,
            updatedAt: updatedAt
        )
    }
}

extension NewOrderDraft {
    static func fixture(
        id: String = "ord_\(UUID().uuidString.lowercased())",
        orderCode: String = "ORD-\(String(UUID().uuidString.prefix(8)).uppercased())",
        orderName: String = "Đơn Test",
        orderKind: OrderKind = .photo2D,
        customerId: String? = nil,
        status: OrderStatus = .new,
        paidAmountVnd: Int64 = 0,
        totalAmountVnd: Int64 = 0,
        paperSize: PaperSize = .a4,
        customPaperWidthMm: Double? = nil,
        customPaperHeightMm: Double? = nil,
        layoutMode: LayoutMode = .grid,
        primaryServiceId: String? = nil,
        presetId: String? = nil,
        templateId: String? = nil,
        targetPrinterId: String? = nil,
        storageMode: StorageMode = .bookmarkReference,
        isInternalBatchRun: Bool = false,
        items: [OrderPhotoItem] = [],
        addons: [OrderAddonItem] = []
    ) -> NewOrderDraft {
        NewOrderDraft(
            id: id,
            orderCode: orderCode,
            orderName: orderName,
            orderKind: orderKind,
            customerId: customerId,
            status: status,
            totalAmountVnd: totalAmountVnd,
            paidAmountVnd: paidAmountVnd,
            paperSize: paperSize,
            customPaperWidthMm: customPaperWidthMm,
            customPaperHeightMm: customPaperHeightMm,
            layoutMode: layoutMode,
            primaryServiceId: primaryServiceId,
            presetId: presetId,
            templateId: templateId,
            isInternalBatchRun: isInternalBatchRun,
            targetPrinterId: targetPrinterId,
            storageMode: storageMode,
            items: items,
            addons: addons
        )
    }
}

extension OrderPhotoItem {
    static func shopFixture(
        id: String = "item_\(UUID().uuidString.lowercased())",
        orderId: String,
        serviceItemId: String? = nil,
        sourceOriginOrderId: String? = nil,
        sourcePathDisplay: String = "photo.jpg",
        bookmarkData: Data? = nil,
        sourceKind: PhotoSourceKind = .image,
        pdfPageIndex: Int? = nil,
        pixelWidth: Int = 2400,
        pixelHeight: Int = 3600,
        quantity: Int = 1,
        isGiftBonusSlot: Bool = false,
        slotOrder: Int = 0
    ) -> OrderPhotoItem {
        OrderPhotoItem(
            id: id,
            orderId: orderId,
            serviceItemId: serviceItemId,
            sourceOriginOrderId: sourceOriginOrderId,
            sourcePathDisplay: sourcePathDisplay,
            bookmarkData: bookmarkData,
            sourceKind: sourceKind,
            pdfPageIndex: pdfPageIndex,
            pixelWidth: pixelWidth,
            pixelHeight: pixelHeight,
            quantity: quantity,
            isGiftBonusSlot: isGiftBonusSlot,
            slotOrder: slotOrder
        )
    }
}
