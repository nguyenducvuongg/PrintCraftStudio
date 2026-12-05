import Foundation
@testable import PrintCraftCore
@testable import PrintCraftShop
import Testing

@Test func tieredPricingSwitchesAt50PhotosAndCalculatesAddons() {
    let svc10x15 = ServiceItem.seedPhoto10x15() // 3000, threshold 50 -> 2500
    let svcPlastic = ServiceItem.seedEpPlastic() // 2000 addon
    let services = [svc10x15.id: svc10x15, svcPlastic.id: svcPlastic]

    let b49 = TieredPricingCalculator.calculate(
        order: .fixture(primaryServiceId: svc10x15.id),
        items: [.fixture(quantity: 49, serviceItemId: svc10x15.id)],
        addons: [],
        servicesById: services
    )
    #expect(b49.totalAmountVnd == 147_000)

    let b55 = TieredPricingCalculator.calculate(
        order: .fixture(primaryServiceId: svc10x15.id),
        items: [
            .fixture(quantity: 55, serviceItemId: svc10x15.id),
            .fixture(quantity: 1, serviceItemId: svc10x15.id, isGiftBonusSlot: true)
        ],
        addons: [.fixture(serviceItemId: svcPlastic.id, quantity: 55, unitPrice: 2_000)],
        servicesById: services
    )
    #expect(b55.totalAmountVnd == 247_500) // 55*2500 + 55*2000 (gift slot is free)
    #expect(b55.addonsTotalVnd == 110_000)
    #expect(b55.unpaidAmountVnd == 247_500)
}

@Test func batchRunIsNonBillable() {
    let svc10x15 = ServiceItem.seedPhoto10x15()
    let svcPlastic = ServiceItem.seedEpPlastic()
    let order = PrintOrder.fixture(
        paidAmountVnd: 50_000,
        layoutMode: .batch,
        primaryServiceId: svc10x15.id,
        isInternalBatchRun: true
    )
    let breakdown = TieredPricingCalculator.calculate(
        order: order,
        items: [.fixture(quantity: 12, serviceItemId: svc10x15.id)],
        addons: [.fixture(serviceItemId: svcPlastic.id, quantity: 12, unitPrice: 2_000)],
        servicesById: [svc10x15.id: svc10x15, svcPlastic.id: svcPlastic]
    )
    #expect(breakdown.totalAmountVnd == 0)
    #expect(breakdown.paidAmountVnd == 0)
    #expect(breakdown.unpaidAmountVnd == 0)
    #expect(breakdown.addonsTotalVnd == 0)
    #expect(breakdown.lineItems.isEmpty)
}

@Test func multiSizeOrderGroupsItemsByEffectiveServiceIdAndRespectsTierPerGroup() {
    let svc10x15 = ServiceItem.seedPhoto10x15() // 3000, >= 50 -> 2500
    let svcPolaroid = ServiceItem.seedPolaroidMini54x86() // 5000
    let services = [svc10x15.id: svc10x15, svcPolaroid.id: svcPolaroid]

    let order = PrintOrder.fixture(
        totalAmountVnd: 175_000,
        paidAmountVnd: 100_000,
        layoutMode: .multiSize,
        primaryServiceId: svc10x15.id
    )
    let items: [OrderPhotoItem] = [
        .fixture(quantity: 30, serviceItemId: nil), // falls back to primaryServiceId (10x15)
        .fixture(quantity: 20, serviceItemId: svc10x15.id), // combined 50 x 10x15 -> 2500 each = 125_000
        .fixture(quantity: 10, serviceItemId: svcPolaroid.id), // 10 x 5000 = 50_000
        .fixture(quantity: 3, serviceItemId: svcPolaroid.id, isGiftBonusSlot: true) // free
    ]

    let breakdown = TieredPricingCalculator.calculate(
        order: order,
        items: items,
        addons: [],
        servicesById: services
    )

    #expect(breakdown.lineItems.count == 2)
    #expect(breakdown.totalAmountVnd == 175_000)
    #expect(breakdown.paidAmountVnd == 100_000)
    #expect(breakdown.unpaidAmountVnd == 75_000)
}

@Test func perSetID3x4RoundsUpSetsOfSix() {
    let svcID3x4 = ServiceItem.seedID3x4() // 30_000 per set of 6
    let services = [svcID3x4.id: svcID3x4]
    let order = PrintOrder.fixture(primaryServiceId: svcID3x4.id)

    let single = TieredPricingCalculator.calculate(
        order: order,
        items: [.fixture(quantity: 1)],
        addons: [],
        servicesById: services
    )
    #expect(single.totalAmountVnd == 30_000)

    let exactOneSet = TieredPricingCalculator.calculate(
        order: order,
        items: [.fixture(quantity: 6)],
        addons: [],
        servicesById: services
    )
    #expect(exactOneSet.totalAmountVnd == 30_000)

    let twoSets = TieredPricingCalculator.calculate(
        order: order,
        items: [.fixture(quantity: 7)],
        addons: [],
        servicesById: services
    )
    #expect(twoSets.totalAmountVnd == 60_000)

    let overpaidOrder = PrintOrder.fixture(
        totalAmountVnd: 100_000,
        paidAmountVnd: 80_000,
        primaryServiceId: svcID3x4.id
    )
    let clampedPaid = TieredPricingCalculator.calculate(
        order: overpaidOrder,
        items: [.fixture(quantity: 6)],
        addons: [],
        servicesById: services
    )
    #expect(clampedPaid.totalAmountVnd == 30_000)
    #expect(clampedPaid.paidAmountVnd == 30_000)
    #expect(clampedPaid.unpaidAmountVnd == 0)
}

@Test func threeDPricingSeamSupportsHeightMmAndVolumeCm3() {
    let svcHeight = ServiceItem(
        id: "svc_3d_height",
        name: "In 3D theo chiều cao",
        applicableKind: .model3D,
        pricingUnit: .perHeightMm,
        unitPriceVnd: 1_500
    )
    let svcVolume = ServiceItem(
        id: "svc_3d_volume",
        name: "In 3D theo thể tích",
        applicableKind: .model3D,
        pricingUnit: .perVolumeCm3,
        unitPriceVnd: 2_500
    )
    let services = [svcHeight.id: svcHeight, svcVolume.id: svcVolume]
    let metadata = Order3DMetadata(
        orderId: "ord_3d_test_01",
        projectRefId: "proj_001",
        targetHeightMm: 120.5,
        estimatedVolumeCm3: 42.2
    )

    let heightOrder = PrintOrder.fixture(
        id: "ord_3d_test_01",
        orderKind: .model3D,
        primaryServiceId: svcHeight.id
    )
    let heightBreakdown = TieredPricingCalculator.calculate(
        order: heightOrder,
        items: [.fixture(orderId: heightOrder.id, quantity: 1, serviceItemId: svcHeight.id)],
        addons: [],
        servicesById: services,
        metadata3D: metadata
    )
    #expect(heightBreakdown.totalAmountVnd == 180_750) // 120.5 * 1500

    let volumeOrder = PrintOrder.fixture(
        id: "ord_3d_test_02",
        orderKind: .model3D,
        primaryServiceId: svcVolume.id
    )
    let volumeBreakdown = TieredPricingCalculator.calculate(
        order: volumeOrder,
        items: [],
        addons: [],
        servicesById: services,
        metadata3D: metadata
    )
    #expect(volumeBreakdown.totalAmountVnd == 105_500) // 42.2 * 2500

    let missingMetadata = TieredPricingCalculator.calculate(
        order: heightOrder,
        items: [.fixture(orderId: heightOrder.id, quantity: 1, serviceItemId: svcHeight.id)],
        addons: [],
        servicesById: services,
        metadata3D: nil
    )
    #expect(missingMetadata.totalAmountVnd == 0)
}

@Test func receiptFormatterFormatsCustomerOrderAndInternalBatchRun() {
    let svc10x15 = ServiceItem.seedPhoto10x15()
    let svcPlastic = ServiceItem.seedEpPlastic()
    let services = [svc10x15.id: svc10x15, svcPlastic.id: svcPlastic]

    let customer = Customer(
        id: "cust_receipt_01",
        fullName: "Nguyễn Minh Anh",
        phone: "0901234567"
    )
    let order = PrintOrder.fixture(
        id: "ord_receipt_01",
        orderCode: "ORD-20261205-001",
        orderName: "Ảnh Giáng Sinh",
        customerId: customer.id,
        totalAmountVnd: 247_500,
        paidAmountVnd: 100_000,
        primaryServiceId: svc10x15.id
    )
    let breakdown = TieredPricingCalculator.calculate(
        order: order,
        items: [.fixture(orderId: order.id, quantity: 55, serviceItemId: svc10x15.id)],
        addons: [.fixture(orderId: order.id, serviceItemId: svcPlastic.id, quantity: 55, unitPrice: 2_000)],
        servicesById: services
    )

    let receipt = ReceiptFormatter.formatText(order: order, breakdown: breakdown, customer: customer)
    #expect(receipt.contains("ORD-20261205-001"))
    #expect(receipt.contains("Nguyễn Minh Anh"))
    #expect(receipt.contains("0901234567"))
    #expect(receipt.contains("In ảnh 10x15"))
    #expect(receipt.contains("Ép plastic"))
    #expect(receipt.contains("247.500 VNĐ"))
    #expect(receipt.contains("100.000 VNĐ"))
    #expect(receipt.contains("147.500 VNĐ"))

    let batchOrder = PrintOrder.fixture(
        id: "ord_batch_01",
        orderCode: "BATCH-20261205-01",
        orderName: "Gom in A4",
        layoutMode: .batch,
        isInternalBatchRun: true
    )
    let batchBreakdown = TieredPricingCalculator.calculate(
        order: batchOrder,
        items: [.fixture(orderId: batchOrder.id, quantity: 8)],
        addons: [],
        servicesById: services
    )
    let batchReceipt = ReceiptFormatter.formatText(order: batchOrder, breakdown: batchBreakdown, customer: nil)
    #expect(batchReceipt.contains("BATCH-20261205-01"))
    #expect(batchReceipt.contains("nội bộ"))
    #expect(batchReceipt.contains("0 VNĐ"))
}

private extension PrintOrder {
    static func fixture(
        id: String = "ord_test_0001",
        orderCode: String = "ORD-TEST-001",
        orderName: String = "Test Order",
        orderKind: OrderKind = .photo2D,
        customerId: String? = nil,
        totalAmountVnd: Int64 = 0,
        paidAmountVnd: Int64 = 0,
        layoutMode: LayoutMode = .grid,
        primaryServiceId: String? = nil,
        isInternalBatchRun: Bool = false
    ) -> PrintOrder {
        PrintOrder(
            id: id,
            orderCode: orderCode,
            orderName: orderName,
            orderKind: orderKind,
            customerId: customerId,
            totalAmountVnd: totalAmountVnd,
            paidAmountVnd: paidAmountVnd,
            layoutMode: layoutMode,
            primaryServiceId: primaryServiceId,
            isInternalBatchRun: isInternalBatchRun
        )
    }
}

private extension OrderPhotoItem {
    static func fixture(
        orderId: String = "ord_test_0001",
        quantity: Int = 1,
        serviceItemId: String? = nil,
        isGiftBonusSlot: Bool = false
    ) -> OrderPhotoItem {
        OrderPhotoItem(
            orderId: orderId,
            serviceItemId: serviceItemId,
            sourcePathDisplay: "fixture.jpg",
            pixelWidth: 2400,
            pixelHeight: 3600,
            quantity: quantity,
            isGiftBonusSlot: isGiftBonusSlot
        )
    }
}

private extension OrderAddonItem {
    static func fixture(
        orderId: String = "ord_test_0001",
        serviceItemId: String,
        quantity: Int = 1,
        unitPrice: Int64
    ) -> OrderAddonItem {
        OrderAddonItem(
            orderId: orderId,
            serviceItemId: serviceItemId,
            quantity: quantity,
            appliedUnitPriceVnd: unitPrice
        )
    }
}
