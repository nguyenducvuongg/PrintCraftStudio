import AppKit
import Foundation
import PrintCraft2DEngine
import PrintCraftCore
import PrintCraftShop
import SwiftUI
import UniformTypeIdentifiers

struct PhotoWorkspaceView: View {
    @Bindable var store: StudioAppStore
    @State private var inspectorTab: Int = 0
    @State private var newOrderName: String = ""
    @State private var selectedCustomerId: String?
    @State private var selectedServiceId: String = "svc_photo_10x15"
    @State private var selectedPresetId: String = ""
    @State private var selectedStorageMode: StorageMode = .bookmarkReference
    @State private var isDropTargeted: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            workflowBar
            if store.activeStep == .newOrder {
                step1NewOrderStrip
            } else if store.activeStep == .intake {
                step2IntakeStrip
            }
            Divider()
            workspaceCenter
            Divider()
            telemetryFooter
        }
        .inspector(isPresented: $store.showInspector) {
            inspectorContent
                .inspectorColumnWidth(min: 280, ideal: 320, max: 380)
        }
        .sheet(item: cropItemBinding) { item in
            CropPanOverlayView(store: store, item: item)
                .environment(\.locale, AppL10n.locale(for: store.preferences.language))
                .preferredColorScheme(store.preferredColorScheme)
        }
        .sheet(item: upscaleItemBinding) { item in
            AIUpscaleCompareView(store: store, item: item)
                .environment(\.locale, AppL10n.locale(for: store.preferences.language))
                .preferredColorScheme(store.preferredColorScheme)
        }
        .sheet(item: $store.pendingPrintJob) { job in
            trialPrintReminderSheet(job)
                .environment(\.locale, AppL10n.locale(for: store.preferences.language))
                .preferredColorScheme(store.preferredColorScheme)
        }
    }

    private var workflowBar: some View {
        HStack(spacing: 8) {
            ForEach(Studio2DStep.allCases) { step in
                Button {
                    store.activeStep = step
                } label: {
                    Text(store.t(step.localizationKey))
                        .font(.callout.weight(store.activeStep == step ? .semibold : .regular))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                }
                .buttonStyle(.bordered)
                .tint(store.activeStep == step ? .accentColor : .secondary)
            }
            Spacer()
            if let order = store.activeOrder?.order {
                Text("\(order.orderCode) • \(order.orderName)")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }
            Button(store.t("intake.addPhotos")) {
                openImportPanel(directories: false)
            }
            Button(store.t("intake.addFolder")) {
                openImportPanel(directories: true)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.bar)
    }

    private var step1NewOrderStrip: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                TextField(store.t("workflow.orderName"), text: $newOrderName)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 220)

                Picker(store.t("workflow.selectCustomer"), selection: $selectedCustomerId) {
                    Text(store.t("workflow.walkInCustomer")).tag(String?.none)
                    ForEach(store.customers) { customer in
                        Text("\(customer.fullName) (\(customer.phone))").tag(Optional(customer.id))
                    }
                }
                .frame(maxWidth: 220)

                Picker(store.t("workflow.selectService"), selection: $selectedServiceId) {
                    ForEach(store.services.filter { !$0.isAddon }) { service in
                        Text(service.name).tag(service.id)
                    }
                }
                .frame(maxWidth: 200)

                Picker(store.t("workflow.selectPreset"), selection: $selectedPresetId) {
                    Text("—").tag("")
                    ForEach(store.presets) { preset in
                        Text(preset.presetName).tag(preset.id)
                    }
                }
                .frame(maxWidth: 220)
            }

            HStack(spacing: 12) {
                Picker(store.t("workflow.storageMode"), selection: $selectedStorageMode) {
                    Text(store.t("workflow.storage.bookmark")).tag(StorageMode.bookmarkReference)
                    Text(store.t("workflow.storage.archived")).tag(StorageMode.archivedCopy)
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 420)

                Spacer()

                Button(store.t("workflow.newOrder")) {
                    Task {
                        let preset = store.presets.first(where: { $0.id == selectedPresetId })
                        let title = newOrderName.trimmingCharacters(in: .whitespacesAndNewlines)
                        await store.startDraftOrder(
                            orderName: title.isEmpty ? nil : title,
                            customerId: selectedCustomerId,
                            serviceId: selectedServiceId,
                            preset: preset,
                            storageMode: selectedStorageMode
                        )
                        store.activeStep = .intake
                    }
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(12)
        .background(.quaternary.opacity(0.4))
    }

    private var step2IntakeStrip: some View {
        HStack(spacing: 12) {
            Image(systemName: "arrow.down.doc.fill")
                .font(.title2)
                .foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(store.t("intake.dropPrompt"))
                    .font(.callout.weight(.semibold))
                Text(store.t("intake.dropHint"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if !store.missingSourceItemIds.isEmpty {
                Button(store.t("intake.relinkMissing")) {
                    openRelinkFolderPanel()
                }
                .tint(.orange)
            }
            Button(store.t("intake.addPhotos")) {
                openImportPanel(directories: false)
            }
            .buttonStyle(.borderedProminent)
            Button(store.t("intake.addFolder")) {
                openImportPanel(directories: true)
            }
        }
        .padding(12)
        .background(isDropTargeted ? Color.accentColor.opacity(0.15) : Color.secondary.opacity(0.08))
    }

    private var workspaceCenter: some View {
        ZStack {
            Canvas1to1View(store: store)
            if (store.activeOrder?.items.isEmpty ?? true) {
                emptyDropOverlay
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            handleDrop(providers: providers)
        }
    }

    private var emptyDropOverlay: some View {
        VStack(spacing: 12) {
            Image(systemName: "photo.stack")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text(store.t("intake.dropPrompt"))
                .font(.headline)
            Text(store.t("intake.dropHint"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(spacing: 10) {
                Button(store.t("intake.addPhotos")) {
                    openImportPanel(directories: false)
                }
                .buttonStyle(.borderedProminent)
                Button(store.t("intake.addFolder")) {
                    openImportPanel(directories: true)
                }
            }
        }
        .padding(24)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(
                    isDropTargeted ? Color.accentColor : Color.secondary.opacity(0.4),
                    style: StrokeStyle(lineWidth: 2, dash: [6])
                )
        )
    }

    private var telemetryFooter: some View {
        VStack(spacing: 6) {
            if let gift = store.layoutResult.emptySlotGiftCandidates.first {
                giftSuggestionBar(gift)
            }
            HStack(spacing: 14) {
                let res = store.layoutResult
                metricChip(store.t("canvas.totalPhotos"), "\(res.totalPlacedPhotos)")
                metricChip(store.t("canvas.totalSheets"), "\(res.totalSheetCount)")
                metricChip(store.t("canvas.utilization"), String(format: "%.1f%%", res.paperUtilizationPercent))
                metricChip(store.t("canvas.waste"), String(format: "%.1f%%", res.paperWastePercent))
                if let sheet = currentSheet {
                    metricChip(store.t("canvas.cutCount"), "\(sheet.straightCutLineCount)")
                }
                let blurryCount = store.activeOrder?.items.filter(\.isBlurryWarning).count ?? 0
                if blurryCount > 0 {
                    Label("\(blurryCount) \(store.t("intake.blurryWarning"))", systemImage: "exclamationmark.triangle")
                        .font(.caption.bold())
                        .foregroundStyle(.orange)
                }
                Spacer()
                if let progress = store.exportProgress {
                    ProgressView(value: progress)
                        .frame(width: 120)
                }
                Text(store.t("canvas.swapHint"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
        }
        .background(.bar)
    }

    private func giftSuggestionBar(_ suggestion: EmptySlotSuggestion) -> some View {
        HStack {
            Image(systemName: "gift.fill")
                .foregroundStyle(.pink)
            Text(store.t("canvas.giftBanner"))
                .font(.caption.weight(.semibold))
            Spacer()
            Button(store.t("canvas.giftAccept")) {
                Task { await store.insertComplimentaryGiftSlot(suggestion) }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            Button(store.t("canvas.giftDismiss")) {
                store.layoutConfig.suggestEmptySlotGifts = false
                store.recomputeLayout()
            }
            .controlSize(.small)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(Color.pink.opacity(0.10))
    }
}

private extension PhotoWorkspaceView {
    var inspectorContent: some View {
        VStack(spacing: 0) {
            Picker("", selection: $inspectorTab) {
                Text(store.t("workflow.step3")).tag(0)
                Text(store.t("workflow.selectTemplate")).tag(1)
            }
            .pickerStyle(.segmented)
            .padding(10)

            Divider()
            if inspectorTab == 0 {
                LayoutConfigSidebarView(store: store)
            } else {
                TemplateGalleryView(store: store)
            }
        }
    }

    func trialPrintReminderSheet(_ job: PendingDirectPrintJob) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(store.t("print.trialTitle"), systemImage: "printer.dotmatrix.filled.and.paper")
                .font(.title3.bold())
            Text(store.t("print.trialMessage"))
                .font(.body)
            Text("\(job.printer.printerName) • \(job.copies) \(store.t("print.copies"))")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack {
                Button(store.t("print.cancel")) {
                    store.pendingPrintJob = nil
                }
                Spacer()
                Button(store.t("print.print1TrialFirst")) {
                    Task { await store.executeDirectPrint(job, isTrialSheet: true) }
                }
                .buttonStyle(.borderedProminent)
                Button(store.t("print.confirmPrintAll")) {
                    Task { await store.executeDirectPrint(job, isTrialSheet: false) }
                }
            }
        }
        .padding(22)
        .frame(width: 480)
    }

    var currentSheet: LayoutSheet? {
        let sheets = store.layoutResult.sheets
        guard sheets.indices.contains(store.selectedSheetIndex) else { return nil }
        return sheets[store.selectedSheetIndex]
    }

    var cropItemBinding: Binding<OrderPhotoItem?> {
        Binding(
            get: {
                guard let id = store.cropEditItemId else { return nil }
                return store.activeOrder?.items.first(where: { $0.id == id })
            },
            set: { newVal in
                store.cropEditItemId = newVal?.id
            }
        )
    }

    var upscaleItemBinding: Binding<OrderPhotoItem?> {
        Binding(
            get: {
                guard let id = store.upscaleItemId else { return nil }
                return store.activeOrder?.items.first(where: { $0.id == id })
            },
            set: { newVal in
                store.upscaleItemId = newVal?.id
            }
        )
    }

    func metricChip(_ title: String, _ value: String) -> some View {
        HStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.monospacedDigit().bold())
        }
    }

    func openImportPanel(directories: Bool) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = !directories
        panel.canChooseDirectories = directories
        panel.allowsMultipleSelection = true
        if !directories {
            panel.allowedContentTypes = [.image, .pdf]
        }
        if panel.runModal() == .OK {
            let urls = panel.urls
            Task { await store.ingestURLs(urls) }
        }
    }

    func openRelinkFolderPanel() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            store.relinkMissingFolder(url)
        }
    }

    func handleDrop(providers: [NSItemProvider]) -> Bool {
        let urlProviders = providers.filter { $0.canLoadObject(ofClass: URL.self) }
        guard !urlProviders.isEmpty else { return false }
        Task {
            var dropped: [URL] = []
            for provider in urlProviders {
                if let url = await loadDroppedURL(from: provider) {
                    dropped.append(url)
                }
            }
            if !dropped.isEmpty {
                await store.ingestURLs(dropped)
            }
        }
        return true
    }

    func loadDroppedURL(from provider: NSItemProvider) async -> URL? {
        await withCheckedContinuation { continuation in
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                continuation.resume(returning: url)
            }
        }
    }
}
