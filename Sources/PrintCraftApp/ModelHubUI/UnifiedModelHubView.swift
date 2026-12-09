import Foundation
import PrintCraftAI
import PrintCraftCore
import SwiftUI

struct UnifiedModelHubView: View {
    @Bindable var store: StudioAppStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                headerBanner
                modelGroup(title: store.t("hub.category2D"), category: .upscale2D)
                modelGroup(title: store.t("hub.categoryBg"), category: .bgRemove)
                modelGroup(title: store.t("hub.category3D"), category: .gen3D)
            }
            .padding(22)
        }
        .task {
            await store.refreshModelCatalog()
            await store.refreshResourceTelemetry()
        }
    }

    private var headerBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "memorychip.fill")
                .font(.title2)
                .foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(store.t("hub.title"))
                    .font(.title3.bold())
                Text(store.t("hub.memoryBudget"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let activeId = store.activeHeavyModelId {
                Text(activeId)
                    .font(.caption.monospaced())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.orange.opacity(0.18), in: Capsule())
            }
            Button(store.t("hub.unloadIdle")) {
                Task { await store.unloadIdleModels() }
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func modelGroup(title: String, category: AIModelCategory) -> some View {
        let models = store.aiModels.filter { $0.category == category }
        return VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            ForEach(models) { model in
                modelRow(model)
            }
        }
    }

    private func modelRow(_ model: InstalledAIModel) -> some View {
        let progress = store.modelDownloadProgress[model.modelId]
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(model.displayName)
                        .font(.subheadline.bold())
                    if model.requiresVaeTiling {
                        badge("VAE Tiling", tint: .orange)
                    }
                    badge(statusLabel(model.status), tint: statusColor(model.status))
                }
                Text(
                    "\(model.runtime.rawValue) • \(model.estimatedDownloadMb) MB • "
                        + String(format: "%.1f GB RAM", model.estimatedPeakRamGb)
                )
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)

                if let sha = model.expectedSha256 {
                    Text("SHA-256: \(String(sha.prefix(16)))…")
                        .font(.caption2.monospaced())
                        .foregroundStyle(.secondary)
                }

                if let progress {
                    ProgressView(value: progress.fractionCompleted)
                        .frame(maxWidth: 260)
                }
            }
            Spacer()
            actionButtons(for: model, isDownloading: progress != nil)
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
    }

    @ViewBuilder
    private func actionButtons(for model: InstalledAIModel, isDownloading: Bool) -> some View {
        if model.status == .phase2Planned {
            Text(store.t("hub.status.phase2"))
                .font(.caption)
                .foregroundStyle(.secondary)
        } else if model.status == .ready {
            HStack(spacing: 8) {
                Button(store.t("hub.verify")) {
                    Task { await store.verifyAIModel(modelId: model.modelId) }
                }
                .controlSize(.small)
                Button(store.t("hub.delete")) {
                    Task { await store.deleteAIModel(modelId: model.modelId) }
                }
                .controlSize(.small)
            }
        } else {
            Button(store.t("hub.download")) {
                Task { await store.downloadAIModel(modelId: model.modelId) }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .disabled(isDownloading)
        }
    }

    private func badge(_ text: String, tint: Color) -> some View {
        Text(text)
            .font(.caption2.bold())
            .foregroundStyle(tint)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(tint.opacity(0.15), in: Capsule())
    }

    private func statusLabel(_ status: AIModelInstallStatus) -> String {
        switch status {
        case .notInstalled:
            return store.t("hub.status.notInstalled")
        case .downloading:
            return store.t("hub.status.downloading")
        case .verifying:
            return store.t("hub.status.verifying")
        case .ready:
            return store.t("hub.status.ready")
        case .corrupted:
            return store.t("hub.status.corrupted")
        case .phase2Planned:
            return store.t("hub.status.phase2")
        }
    }

    private func statusColor(_ status: AIModelInstallStatus) -> Color {
        switch status {
        case .ready:
            return .green
        case .downloading, .verifying:
            return .blue
        case .corrupted:
            return .red
        case .phase2Planned:
            return .purple
        case .notInstalled:
            return .secondary
        }
    }
}
