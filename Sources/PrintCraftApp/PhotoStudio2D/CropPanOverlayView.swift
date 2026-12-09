import AppKit
import CoreGraphics
import Foundation
import PrintCraft2DEngine
import PrintCraftCore
import PrintCraftShop
import SwiftUI

struct CropPanOverlayView: View {
    @Bindable var store: StudioAppStore
    @Environment(\.dismiss) private var dismiss

    let item: OrderPhotoItem

    @State private var cropX: Double
    @State private var cropY: Double
    @State private var cropZoom: Double
    @State private var brightness: Double
    @State private var contrast: Double
    @State private var temperature: Double
    @State private var colorPreset: ColorPresetName
    @State private var previewImage: NSImage?
    @State private var dragStart: (x: Double, y: Double)?

    init(store: StudioAppStore, item: OrderPhotoItem) {
        self.store = store
        self.item = item
        self._cropX = State(initialValue: item.cropX)
        self._cropY = State(initialValue: item.cropY)
        self._cropZoom = State(initialValue: item.cropZoom)
        self._brightness = State(initialValue: item.brightness)
        self._contrast = State(initialValue: item.contrast)
        self._temperature = State(initialValue: item.temperature)
        self._colorPreset = State(initialValue: item.colorPreset)
    }

    var body: some View {
        VStack(spacing: 14) {
            headerBar
            Divider()
            HStack(spacing: 16) {
                previewStage
                controlsColumn
                    .frame(width: 280)
            }
        }
        .padding(18)
        .frame(width: 780, height: 540)
        .onAppear { refreshPreview() }
        .onChange(of: draftKey) { _, _ in refreshPreview() }
    }

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.t("crop.title"))
                    .font(.headline)
                Text(item.sourcePathDisplay)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            dpiBadge
            Button(store.t("crop.done")) {
                dismiss()
            }
        }
    }

    private var dpiBadge: some View {
        let check = DpiAnalyzer.compute(
            pixelWidth: item.pixelWidth,
            pixelHeight: item.pixelHeight,
            targetMm: SizeMm(width: item.photoWidthMm, height: item.photoHeightMm),
            cropZoom: cropZoom
        )
        return Label(
            String(format: "%.0f DPI", check.effectiveDpi),
            systemImage: check.isBlurryWarning ? "exclamationmark.triangle.fill" : "checkmark.seal.fill"
        )
        .font(.caption.monospacedDigit().bold())
        .foregroundStyle(check.isBlurryWarning ? .orange : .green)
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(.quaternary, in: Capsule())
    }

    private var previewStage: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.black.opacity(0.08))
            if let previewImage {
                Image(nsImage: previewImage)
                    .resizable()
                    .scaledToFit()
                    .padding(12)
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .gesture(
            DragGesture()
                .onChanged { value in
                    if dragStart == nil {
                        dragStart = (cropX, cropY)
                    }
                    guard let start = dragStart else { return }
                    cropX = min(1.0, max(0.0, start.x - Double(value.translation.width) / 220.0))
                    cropY = min(1.0, max(0.0, start.y - Double(value.translation.height) / 220.0))
                }
                .onEnded { _ in
                    dragStart = nil
                }
        )
    }

    private var controlsColumn: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(store.t("crop.zoom"))
                        .font(.caption)
                    Spacer()
                    Text(String(format: "%.2fx", cropZoom))
                        .font(.caption.monospacedDigit())
                }
                Slider(value: $cropZoom, in: 1.0...4.0, step: 0.05)

                HStack {
                    Text(store.t("crop.panX"))
                        .font(.caption)
                    Slider(value: $cropX, in: 0.0...1.0, step: 0.01)
                }
                HStack {
                    Text(store.t("crop.panY"))
                        .font(.caption)
                    Slider(value: $cropY, in: 0.0...1.0, step: 0.01)
                }
                Button(store.t("crop.resetCrop")) {
                    cropX = 0.5
                    cropY = 0.5
                    cropZoom = 1.0
                }
                .controlSize(.small)
            }

            Divider()

            ColorAdjustmentPanelView(
                store: store,
                brightness: $brightness,
                contrast: $contrast,
                temperature: $temperature,
                colorPreset: $colorPreset,
                onSaveSingle: {
                    store.updateSingleItem(editedItem())
                    dismiss()
                },
                onApplyBatch: {
                    let adjustments = ColorAdjustmentValues(
                        brightness: brightness,
                        contrast: contrast,
                        temperature: temperature,
                        colorPreset: colorPreset
                    )
                    store.updateSingleItem(editedItem())
                    Task {
                        await store.applyColorToAllItems(adjustments)
                        dismiss()
                    }
                }
            )
            Spacer()
        }
    }

    private var draftKey: [Double] {
        [cropX, cropY, cropZoom, brightness, contrast, temperature, Double(colorPreset.hashValue)]
    }

    private func editedItem() -> OrderPhotoItem {
        OrderPhotoItem(
            id: item.id,
            orderId: item.orderId,
            serviceItemId: item.serviceItemId,
            sourceOriginOrderId: item.sourceOriginOrderId,
            sourcePathDisplay: item.sourcePathDisplay,
            bookmarkData: item.bookmarkData,
            archivedRelPath: item.archivedRelPath,
            sourceKind: item.sourceKind,
            pdfPageIndex: item.pdfPageIndex,
            pixelWidth: item.pixelWidth,
            pixelHeight: item.pixelHeight,
            photoWidthMm: item.photoWidthMm,
            photoHeightMm: item.photoHeightMm,
            quantity: item.quantity,
            cropX: cropX,
            cropY: cropY,
            cropZoom: cropZoom,
            brightness: brightness,
            contrast: contrast,
            temperature: temperature,
            colorPreset: colorPreset,
            borderStyle: item.borderStyle,
            cornerRadiusMm: item.cornerRadiusMm,
            enableBleed: item.enableBleed,
            frameStyleId: item.frameStyleId,
            isPolaroidMini: item.isPolaroidMini,
            isGiftBonusSlot: item.isGiftBonusSlot,
            aiEnhanced: item.aiEnhanced,
            aiEnhancementModel: item.aiEnhancementModel,
            enhancedCacheRelPath: item.enhancedCacheRelPath,
            slotOrder: item.slotOrder
        )
    }

    private func refreshPreview() {
        guard let sourceURL = store.resolvedSourceURLs[item.id] else { return }
        let aspect = item.photoWidthMm / max(1.0, item.photoHeightMm)
        let targetSize = CGSize(width: 440.0, height: max(80.0, (440.0 / max(0.2, aspect)).rounded()))
        let draft = editedItem()
        if let cgImage = try? store.imagePipeline.renderPreviewCGImage(
            item: draft,
            sourceURL: sourceURL,
            targetPixelSize: targetSize,
            softProofIccURL: nil
        ) {
            previewImage = NSImage(cgImage: cgImage, size: targetSize)
        }
    }
}
