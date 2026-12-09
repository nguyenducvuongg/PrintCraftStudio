import AppKit
import Foundation
import PrintCraftAI
import PrintCraftCore
import SwiftUI

struct AIUpscaleCompareView: View {
    @Bindable var store: StudioAppStore
    @Environment(\.dismiss) private var dismiss

    let item: OrderPhotoItem

    @State private var tier: UpscaleTier = .fastBatch
    @State private var selectedModelId: String = "real-esrgan-x4-coreml"
    @State private var scaleFactor: Int = 2
    @State private var enableVaeTiling: Bool = true
    @State private var preserveLab: Bool = true
    @State private var splitPosition: Double = 0.5
    @State private var isRunning: Bool = false
    @State private var progressFraction: Double = 0.0
    @State private var statusText: String = ""
    @State private var outputURL: URL?
    @State private var originalImage: NSImage?
    @State private var restoredImage: NSImage?
    @State private var activeTask: Task<Void, Never>?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            headerRow
            Divider()
            controlsRow
            comparisonCanvas
            footerRow
        }
        .padding(20)
        .frame(width: 760, height: 560)
        .onAppear {
            if let url = store.resolvedSourceURLs[item.id] {
                originalImage = NSImage(contentsOf: url)
            }
        }
        .onDisappear {
            activeTask?.cancel()
        }
    }

    private var headerRow: some View {
        HStack {
            Text(store.t("ai.title"))
                .font(.title3.bold())
            Spacer()
            Button(store.t("crop.done")) {
                activeTask?.cancel()
                dismiss()
            }
        }
    }

    private var controlsRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Picker("", selection: $tier) {
                    Text(store.t("ai.tierFast")).tag(UpscaleTier.fastBatch)
                    Text(store.t("ai.tierSeedVR2")).tag(UpscaleTier.seedVR2Restore)
                }
                .pickerStyle(.segmented)
                .onChange(of: tier) { _, newTier in
                    selectedModelId = newTier == .fastBatch
                        ? "real-esrgan-x4-coreml"
                        : ModelCatalog.recommended2DUpscalerId
                }

                Picker(store.t("ai.modelSelect"), selection: $selectedModelId) {
                    ForEach(tierModels) { model in
                        Text(model.displayName).tag(model.modelId)
                    }
                }
                .frame(maxWidth: 260)

                Picker(store.t("ai.scaleFactor"), selection: $scaleFactor) {
                    Text("2×").tag(2)
                    Text("4×").tag(4)
                }
                .pickerStyle(.segmented)
                .frame(width: 100)
            }

            HStack(spacing: 16) {
                if tier == .seedVR2Restore {
                    Toggle(store.t("ai.vaeTiling"), isOn: $enableVaeTiling)
                }
                Toggle(store.t("ai.preserveLab"), isOn: $preserveLab)
                Spacer()
                if isRunning {
                    Button(store.t("ai.cancel")) {
                        activeTask?.cancel()
                        isRunning = false
                    }
                } else {
                    Button(store.t("ai.runUpscale")) {
                        startUpscale()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }

            if isRunning || !statusText.isEmpty {
                HStack {
                    ProgressView(value: progressFraction)
                        .frame(maxWidth: 240)
                    Text(statusText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var comparisonCanvas: some View {
        VStack(spacing: 6) {
            GeometryReader { proxy in
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.black.opacity(0.08))
                    if let originalImage {
                        Image(nsImage: originalImage)
                            .resizable()
                            .scaledToFit()
                    }
                    if let restoredImage {
                        Image(nsImage: restoredImage)
                            .resizable()
                            .scaledToFit()
                            .mask(
                                HStack(spacing: 0) {
                                    Color.clear.frame(width: proxy.size.width * splitPosition)
                                    Color.black
                                }
                            )
                    }
                    Rectangle()
                        .fill(Color.accentColor)
                        .frame(width: 2)
                        .offset(x: (splitPosition - 0.5) * proxy.size.width)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack {
                Text(store.t("ai.beforeLabel"))
                    .font(.caption)
                Slider(value: $splitPosition, in: 0.05...0.95)
                Text(store.t("ai.afterLabel"))
                    .font(.caption)
            }
        }
    }

    private var footerRow: some View {
        HStack {
            Text(store.t("crop.nonDestructiveHint"))
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Button(store.t("ai.applyResult")) {
                applyUpscaledOutput()
            }
            .buttonStyle(.borderedProminent)
            .disabled(outputURL == nil || restoredImage == nil)
        }
    }

    private var tierModels: [InstalledAIModel] {
        if tier == .fastBatch {
            return store.aiModels.filter { $0.category == .upscale2D && $0.runtime == .coreml }
        }
        return store.aiModels.filter { $0.category == .upscale2D && $0.runtime == .mlxSwift }
    }

    private func startUpscale() {
        guard let sourceURL = store.resolvedSourceURLs[item.id] else { return }
        isRunning = true
        progressFraction = 0.0
        let destRel = "upscaled_\(item.id)_\(scaleFactor)x.png"
        let destURL = store.storagePaths.aiTempDir.appendingPathComponent(destRel)
        let request = UpscaleRequest(
            itemId: item.id,
            sourceURL: sourceURL,
            scaleFactor: scaleFactor,
            tier: tier,
            modelId: selectedModelId,
            preserveOriginalColorLab: preserveLab,
            enableVaeTiling: enableVaeTiling || selectedModelId.contains("7b"),
            tileSizePx: 512
        )

        activeTask = Task {
            do {
                let upscaler: any ImageUpscalerProtocol = tier == .fastBatch
                    ? FastBatchCoreMLUpscaler(memoryArbiter: store.memoryArbiter)
                    : SeedVR2MLXUpscaler(memoryArbiter: store.memoryArbiter)
                let result = try await upscaler.upscale(request, outputURL: destURL) { frac, msg in
                    Task { @MainActor in
                        progressFraction = frac
                        statusText = msg
                    }
                }
                outputURL = result.outputURL
                restoredImage = NSImage(contentsOf: result.outputURL)
                statusText = "\(result.outputWidth)×\(result.outputHeight) px (\(Int(result.durationMs.rounded())) ms)"
            } catch {
                statusText = error.localizedDescription
            }
            isRunning = false
            await store.refreshResourceTelemetry()
        }
    }

    private func applyUpscaledOutput() {
        guard let outputURL else { return }
        let rel = outputURL.lastPathComponent
        let updated = OrderPhotoItem(
            id: item.id,
            orderId: item.orderId,
            serviceItemId: item.serviceItemId,
            sourceOriginOrderId: item.sourceOriginOrderId,
            sourcePathDisplay: item.sourcePathDisplay,
            bookmarkData: item.bookmarkData,
            archivedRelPath: item.archivedRelPath,
            sourceKind: item.sourceKind,
            pdfPageIndex: item.pdfPageIndex,
            pixelWidth: item.pixelWidth * scaleFactor,
            pixelHeight: item.pixelHeight * scaleFactor,
            photoWidthMm: item.photoWidthMm,
            photoHeightMm: item.photoHeightMm,
            quantity: item.quantity,
            cropX: item.cropX,
            cropY: item.cropY,
            cropZoom: item.cropZoom,
            brightness: item.brightness,
            contrast: item.contrast,
            temperature: item.temperature,
            colorPreset: item.colorPreset,
            borderStyle: item.borderStyle,
            cornerRadiusMm: item.cornerRadiusMm,
            enableBleed: item.enableBleed,
            frameStyleId: item.frameStyleId,
            isPolaroidMini: item.isPolaroidMini,
            isGiftBonusSlot: item.isGiftBonusSlot,
            aiEnhanced: true,
            aiEnhancementModel: mappedModelKind(selectedModelId),
            enhancedCacheRelPath: rel,
            slotOrder: item.slotOrder
        )
        store.updateSingleItem(updated)
        dismiss()
    }

    private func mappedModelKind(_ modelId: String) -> AIEnhancementModelKind {
        switch modelId {
        case "real-esrgan-x4-coreml":
            return .realEsrgan
        case "gfpgan-face-restore-coreml":
            return .faceRestore
        case "seedvr2-3b-mlx-int8":
            return .seedVR23BInt8
        case "seedvr2-3b-mlx-fp16":
            return .seedVR23BFp16
        case "seedvr2-7b-q4":
            return .seedVR27BQ4
        default:
            return .none
        }
    }
}
