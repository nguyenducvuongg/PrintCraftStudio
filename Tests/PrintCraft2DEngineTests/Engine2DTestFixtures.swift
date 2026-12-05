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
