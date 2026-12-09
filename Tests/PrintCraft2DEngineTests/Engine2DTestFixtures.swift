import Foundation
@testable import PrintCraftCore

extension OrderPhotoItem {
    static func fixture(
        id: String = "item_\(UUID().uuidString.lowercased())",
        orderId: String = "ord_test_0001",
        serviceItemId: String? = nil,
        sourceOriginOrderId: String? = nil,
        sourcePathDisplay: String = "photo.jpg",
        pixelWidth: Int = 2400,
        pixelHeight: Int = 3600,
        photoWidthMm: Double = 60.0,
        photoHeightMm: Double = 90.0,
        quantity: Int = 1,
        brightness: Double = 0.0,
        contrast: Double = 0.0,
        temperature: Double = 0.0,
        colorPreset: ColorPresetName = .none,
        borderStyle: BorderStyle = .none,
        cornerRadiusMm: Double = 0.0,
        enableBleed: Bool = true,
        frameStyleId: String? = nil,
        isPolaroidMini: Bool = false,
        isGiftBonusSlot: Bool = false,
        slotOrder: Int = 0
    ) -> OrderPhotoItem {
        OrderPhotoItem(
            id: id,
            orderId: orderId,
            serviceItemId: serviceItemId,
            sourceOriginOrderId: sourceOriginOrderId,
            sourcePathDisplay: sourcePathDisplay,
            pixelWidth: pixelWidth,
            pixelHeight: pixelHeight,
            photoWidthMm: photoWidthMm,
            photoHeightMm: photoHeightMm,
            quantity: quantity,
            brightness: brightness,
            contrast: contrast,
            temperature: temperature,
            colorPreset: colorPreset,
            borderStyle: borderStyle,
            cornerRadiusMm: cornerRadiusMm,
            enableBleed: enableBleed,
            frameStyleId: frameStyleId,
            isPolaroidMini: isPolaroidMini,
            isGiftBonusSlot: isGiftBonusSlot,
            slotOrder: slotOrder
        )
    }
}

extension PrinterConfiguration {
    static func fixture(
        id: String = "printer_test_001",
        printerName: String = "Test Photo Printer",
        driverName: String = "TEST_PHOTO_PRINTER",
        iccProfileRelPath: String? = nil,
        offsetTop: Double = 0.0,
        offsetBottom: Double = 0.0,
        offsetLeft: Double = 0.0,
        offsetRight: Double = 0.0,
        outputColorSpace: PrintColorSpace = .srgb,
        defaultResolutionDpi: Int = 300,
        supportedPaperSizes: [PaperSize] = [.a4, .a5, .p10x15]
    ) -> PrinterConfiguration {
        PrinterConfiguration(
            id: id,
            printerName: printerName,
            driverName: driverName,
            iccProfileRelPath: iccProfileRelPath,
            outputColorSpace: outputColorSpace,
            offsetTopMm: offsetTop,
            offsetBottomMm: offsetBottom,
            offsetLeftMm: offsetLeft,
            offsetRightMm: offsetRight,
            defaultResolutionDpi: defaultResolutionDpi,
            supportedPaperSizes: supportedPaperSizes
        )
    }
}
