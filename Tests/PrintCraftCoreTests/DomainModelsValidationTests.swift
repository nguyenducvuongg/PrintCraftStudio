import Foundation
@testable import PrintCraftCore
import Testing

@Test func orderPhotoItemComputesBlurFlagBelow200Dpi() {
    let dpi = OrderPhotoItem.computeEffectiveDpi(
        pixelWidth: 600,
        pixelHeight: 800,
        photoWidthMm: 100,
        photoHeightMm: 150,
        cropZoom: 1.0
    )
    #expect(dpi < 200.0)
    #expect(OrderPhotoItem.isBlurry(dpi: dpi) == true)
}

@Test func printerCalibrationRigidTranslationPreservesCenterAnd1to1Scale() {
    let config = PrinterConfiguration(
        id: "printer_1",
        printerName: "Epson L8050",
        driverName: "EPSON_L8050",
        iccProfileRelPath: nil,
        outputColorSpace: .srgb,
        offsetTopMm: 1.0,
        offsetBottomMm: -1.0,
        offsetLeftMm: 2.0,
        offsetRightMm: 0.0,
        defaultResolutionDpi: 300,
        supportedPaperSizes: [.a4, .p10x15]
    )
    let shift = config.rigidCenteringShiftMm()
    #expect(abs(shift.dxMm - (-1.0)) < 0.001)
    #expect(abs(shift.dyMm - 1.0) < 0.001)
}

@Test func appPreferencesDefaultToVietnameseAndPrivacyProtectedLocalFirst() {
    let prefs = AppPreferences.defaultPreferences
    #expect(prefs.language == .vietnamese)
    #expect(prefs.appearanceMode == .system)
    #expect(prefs.measurementDisplayUnit == .mm)
    #expect(prefs.respectLowPowerMode == true)
    #expect(prefs.geminiConnectorMode == .disabled)
    #expect(prefs.cloudPrivacyConsentRequired == true)
    #expect(CanvasSurfacePolicy.sheetPaperHexColor(for: .system) == "#FFFFFF")
    #expect(CanvasSurfacePolicy.sheetPaperHexColor(for: .light) == "#FFFFFF")
    #expect(CanvasSurfacePolicy.sheetPaperHexColor(for: .dark) == "#FFFFFF")

    let order = PrintOrder.fixture()
    #expect(order.cutLineStyle == .marginTicks)
    #expect(order.manualCutOptimization == true)
}

@Test func printerCalibrationClampsOffsetsToMinus25Through25MmAndValidatesDpi() {
    let clamped = PrinterConfiguration(
        id: "printer_clamp",
        printerName: "Canon G670",
        driverName: "CANON_G670",
        iccProfileRelPath: nil,
        outputColorSpace: .cmyk,
        offsetTopMm: 42.0,
        offsetBottomMm: -37.5,
        offsetLeftMm: 99.0,
        offsetRightMm: -25.5,
        defaultResolutionDpi: 150,
        supportedPaperSizes: [.a4, .a5, .p10x15]
    )
    #expect(clamped.offsetTopMm == 25.0)
    #expect(clamped.offsetBottomMm == -25.0)
    #expect(clamped.offsetLeftMm == 25.0)
    #expect(clamped.offsetRightMm == -25.0)
    #expect(clamped.defaultResolutionDpi == 300)

    let shift = clamped.rigidCenteringShiftMm()
    #expect(abs(shift.dxMm - (-25.0)) < 0.001)
    #expect(abs(shift.dyMm - 25.0) < 0.001)

    let nonFinite = PrinterConfiguration(
        id: "printer_nan",
        printerName: "NaN Guard",
        driverName: "NAN_GUARD",
        offsetTopMm: .nan,
        offsetBottomMm: .infinity,
        offsetLeftMm: -.infinity,
        offsetRightMm: 0.0,
        defaultResolutionDpi: 600,
        supportedPaperSizes: [.a4]
    )
    #expect(nonFinite.offsetTopMm == 0.0)
    #expect(nonFinite.offsetBottomMm == 0.0)
    #expect(nonFinite.offsetLeftMm == 0.0)
    #expect(nonFinite.defaultResolutionDpi == 600)
}

@Test func orderPhotoItemClampsCropZoomAndBoundsAndFlagsZoomBlur() {
    let lowZoom = OrderPhotoItem(
        orderId: "ord_20261205_01",
        sourcePathDisplay: "portrait.jpg",
        sourceKind: .image,
        pdfPageIndex: 3,
        pixelWidth: 1200,
        pixelHeight: 1800,
        photoWidthMm: 100.0,
        photoHeightMm: 150.0,
        quantity: 0,
        cropX: -0.5,
        cropY: 1.5,
        cropZoom: 0.2,
        brightness: -150.0,
        contrast: 150.0,
        temperature: 200.0,
        cornerRadiusMm: 80.0,
        slotOrder: -4
    )
    #expect(lowZoom.cropZoom == 1.0)
    #expect(lowZoom.cropX == 0.0)
    #expect(lowZoom.cropY == 1.0)
    #expect(lowZoom.quantity == 1)
    #expect(lowZoom.brightness == -100.0)
    #expect(lowZoom.contrast == 100.0)
    #expect(lowZoom.temperature == 100.0)
    #expect(lowZoom.cornerRadiusMm == 50.0)
    #expect(lowZoom.slotOrder == 0)
    #expect(lowZoom.pdfPageIndex == nil)
    #expect(lowZoom.calculatedDpi > 300.0)
    #expect(lowZoom.isBlurryWarning == false)

    let highZoom = OrderPhotoItem(
        orderId: "ord_20261205_01",
        sourcePathDisplay: "invite.pdf",
        sourceKind: .pdfPage,
        pdfPageIndex: -2,
        pixelWidth: 1200,
        pixelHeight: 1800,
        photoWidthMm: 100.0,
        photoHeightMm: 150.0,
        quantity: 9999,
        cropZoom: 25.0
    )
    #expect(highZoom.cropZoom == 10.0)
    #expect(highZoom.quantity == 5000)
    #expect(highZoom.pdfPageIndex == 0)
    #expect(highZoom.calculatedDpi < 200.0)
    #expect(highZoom.isBlurryWarning == true)

    let twoXZoom = OrderPhotoItem.computeEffectiveDpi(
        pixelWidth: 1200,
        pixelHeight: 1800,
        photoWidthMm: 100.0,
        photoHeightMm: 150.0,
        cropZoom: 2.0
    )
    #expect(twoXZoom < 200.0)
    #expect(OrderPhotoItem.isBlurry(dpi: twoXZoom) == true)
}

@Test func printOrderComputesUnpaidAmountAndEnforcesBatchInvariants() {
    let partial = PrintOrder(
        id: "ord_20261205_01",
        orderCode: "ORD-20261205-001",
        orderName: "Khach Le 10x15",
        customerId: "cust_001",
        totalAmountVnd: 100_000,
        paidAmountVnd: 40_000,
        gapBetweenPhotosMm: -3.0,
        marginTopMm: 150.0,
        bleedMarginMm: 40.0,
        cutLineThicknessPt: 0.1
    )
    #expect(partial.totalAmountVnd == 100_000)
    #expect(partial.paidAmountVnd == 40_000)
    #expect(partial.unpaidAmountVnd == 60_000)
    #expect(partial.paymentStatus == .unpaid)
    #expect(partial.gapBetweenPhotosMm == 0.0)
    #expect(partial.marginTopMm == 100.0)
    #expect(partial.bleedMarginMm == 20.0)
    #expect(partial.cutLineThicknessPt == 0.25)

    let overpaid = PrintOrder(
        id: "ord_20261205_02",
        orderCode: "ORD-20261205-002",
        orderName: "Thanh Toan Du",
        customerId: "cust_001",
        totalAmountVnd: 100_000,
        paidAmountVnd: 180_000
    )
    #expect(overpaid.paidAmountVnd == 100_000)
    #expect(overpaid.unpaidAmountVnd == 0)
    #expect(overpaid.paymentStatus == .paid)

    let negativeAmounts = PrintOrder(
        id: "ord_20261205_03",
        orderCode: "ORD-20261205-003",
        orderName: "Am Tien",
        totalAmountVnd: -50_000,
        paidAmountVnd: -10_000
    )
    #expect(negativeAmounts.totalAmountVnd == 0)
    #expect(negativeAmounts.paidAmountVnd == 0)
    #expect(negativeAmounts.unpaidAmountVnd == 0)
    #expect(negativeAmounts.paymentStatus == .paid)

    let internalBatch = PrintOrder(
        id: "ord_20261205_04",
        orderCode: "ORD-20261205-004",
        orderName: "Batch Gom Don",
        customerId: "cust_should_be_cleared",
        totalAmountVnd: 250_000,
        paidAmountVnd: 100_000,
        layoutMode: .grid,
        isInternalBatchRun: true
    )
    #expect(internalBatch.isInternalBatchRun == true)
    #expect(internalBatch.customerId == nil)
    #expect(internalBatch.totalAmountVnd == 0)
    #expect(internalBatch.paidAmountVnd == 0)
    #expect(internalBatch.unpaidAmountVnd == 0)
    #expect(internalBatch.paymentStatus == .paid)

    let batchLayoutOrder = PrintOrder(
        id: "ord_20261205_05",
        orderCode: "ORD-20261205-005",
        orderName: "Batch Layout",
        customerId: "cust_should_be_cleared",
        totalAmountVnd: 90_000,
        paidAmountVnd: 30_000,
        layoutMode: .batch,
        isInternalBatchRun: false
    )
    #expect(batchLayoutOrder.isInternalBatchRun == true)
    #expect(batchLayoutOrder.customerId == nil)
    #expect(batchLayoutOrder.totalAmountVnd == 0)
    #expect(batchLayoutOrder.paidAmountVnd == 0)
    #expect(batchLayoutOrder.unpaidAmountVnd == 0)
}

@Test func catalogAI3DCustomerBoundsAndCanonicalEnumsRoundTrip() throws {
    #expect(PaperSize.a4.rawValue == "A4")
    #expect(PaperSize.a5.rawValue == "A5")
    #expect(PaperSize.p10x15.rawValue == "10x15")
    #expect(PaperSize.custom.rawValue == "custom")
    #expect(AppLanguage.vietnamese.rawValue == "vi")
    #expect(AppLanguage.english.rawValue == "en")
    #expect(BorderStyle.thickBase.rawValue == "thick_base")
    #expect(ColorPresetName.brightSkin.rawValue == "bright_skin")
    #expect(CutLineStyle.marginTicks.rawValue == "margin_ticks")
    #expect(CutLineStyle.fullThroughLines.rawValue == "full_through")
    #expect(CutLineStyle.sharedCutLines.rawValue == "shared_cut")
    #expect(CutLineStyle.cornerTicks.rawValue == "corner_ticks")
    #expect(CutLineContrastMode.darkGray.rawValue == "dark_gray")
    #expect(CutLineContrastMode.highContrastDualTone.rawValue == "high_contrast_dual_tone")
    #expect(GeminiConnectorMode.disabled.rawValue == "disabled")
    #expect(GeminiConnectorMode.agyGoogleOnePro.rawValue == "agy_google_one_pro")
    #expect(GeminiConnectorMode.geminiApiKey.rawValue == "gemini_api_key")

    let customer = Customer(
        id: "cust_001",
        fullName: "  Nguyen Van A  ",
        phone: "090 123 4567",
        totalOrdersCount: -2,
        totalSpentVnd: -100,
        outstandingDebtVnd: -50
    )
    #expect(customer.fullName == "Nguyen Van A")
    #expect(customer.phone == "0901234567")
    #expect(customer.totalOrdersCount == 0)
    #expect(customer.totalSpentVnd == 0)
    #expect(customer.outstandingDebtVnd == 0)

    let addon = OrderAddonItem(
        orderId: "ord_20261205_01",
        serviceItemId: "svc_ep_plastic",
        quantity: 0,
        appliedUnitPriceVnd: 2000
    )
    #expect(addon.quantity == 1)
    #expect(addon.lineTotalVnd == 2000)

    let service = ServiceItem(
        id: "svc_10x15",
        name: "In anh 10x15",
        unitPriceVnd: -500,
        tieredPriceThreshold: 1,
        tieredUnitPriceVnd: -100,
        defaultPhotoWidthMm: 2.0,
        defaultPhotoHeightMm: 2000.0,
        defaultPaperSize: .p10x15,
        defaultQuantityPerSet: 0
    )
    #expect(service.unitPriceVnd == 0)
    #expect(service.tieredPriceThreshold == 2)
    #expect(service.tieredUnitPriceVnd == 0)
    #expect(service.defaultPhotoWidthMm == 5.0)
    #expect(service.defaultPhotoHeightMm == 1500.0)
    #expect(service.defaultQuantityPerSet == 1)

    let meta3D = Order3DMetadata(
        orderId: "ord_20261205_01",
        projectRefId: "proj_0001",
        targetHeightMm: 900.0,
        estimatedVolumeCm3: -5.0,
        partCount: 0,
        connectorToleranceMm: 2.0
    )
    #expect(meta3D.targetHeightMm == 500.0)
    #expect(meta3D.estimatedVolumeCm3 == 0.0)
    #expect(meta3D.partCount == 1)
    #expect(meta3D.connectorToleranceMm == 1.0)

    let aiModel = InstalledAIModel(
        modelId: "seedvr2-3b-mlx-int8",
        displayName: "SeedVR2 3B INT8",
        category: .upscale2D,
        runtime: .mlxSwift,
        estimatedDownloadMb: -10,
        estimatedPeakRamGb: -2.0
    )
    #expect(aiModel.id == "seedvr2-3b-mlx-int8")
    #expect(aiModel.estimatedDownloadMb == 0)
    #expect(aiModel.estimatedPeakRamGb == 0.0)

    let prefs = AppPreferences.defaultPreferences
    let encoded = try JSONEncoder().encode(prefs)
    let decoded = try JSONDecoder().decode(AppPreferences.self, from: encoded)
    #expect(decoded == prefs)
    #expect(MeasurementUnit.cm.millimetersPerUnit == 10.0)
    #expect(MeasurementUnit.mm.millimetersPerUnit == 1.0)

    let customOrder = PrintOrder(
        id: "ord_custom_01",
        orderCode: "ORD-CUSTOM",
        orderName: "Custom Size",
        paperSize: .custom,
        customPaperWidthMm: 5.0,
        customPaperHeightMm: 2000.0
    )
    #expect(customOrder.customPaperWidthMm == 10.0)
    #expect(customOrder.customPaperHeightMm == 1500.0)

    let preset = PrintPreset(
        id: "preset_1",
        presetName: "Custom Preset",
        paperSize: .custom,
        customPaperWidthMm: 4.0,
        customPaperHeightMm: 1600.0,
        photoWidthMm: 2.0,
        photoHeightMm: 1800.0,
        cornerRadiusMm: 80.0,
        cutLineThicknessPt: 2.0
    )
    #expect(preset.customPaperWidthMm == 10.0)
    #expect(preset.customPaperHeightMm == 1500.0)
    #expect(preset.photoWidthMm == 5.0)
    #expect(preset.photoHeightMm == 1500.0)
    #expect(preset.cornerRadiusMm == 50.0)
    #expect(preset.cutLineThicknessPt == 1.0)

    let template = PrintTemplate(
        id: "tpl_xmas_snow_ice",
        templateName: "Trang tuyet xanh bang",
        category: .seasonal,
        seasonType: .christmas,
        previewThumbnailRelPath: "xmas_snow_ice_thumb.png",
        defaultCornerRadiusMm: 75.0
    )
    #expect(template.defaultCornerRadiusMm == 50.0)

    let orderRoundTrip = try JSONDecoder().decode(PrintOrder.self, from: JSONEncoder().encode(customOrder))
    #expect(orderRoundTrip == customOrder)
}

private extension PrintOrder {
    static func fixture(
        id: String = "ord_fixture_001",
        orderCode: String = "ORD-20261205-001",
        orderName: String = "Test Order",
        customerId: String? = nil,
        totalAmountVnd: Int64 = 0,
        paidAmountVnd: Int64 = 0,
        layoutMode: LayoutMode = .grid,
        isInternalBatchRun: Bool = false
    ) -> PrintOrder {
        PrintOrder(
            id: id,
            orderCode: orderCode,
            orderName: orderName,
            customerId: customerId,
            totalAmountVnd: totalAmountVnd,
            paidAmountVnd: paidAmountVnd,
            layoutMode: layoutMode,
            isInternalBatchRun: isInternalBatchRun
        )
    }
}
