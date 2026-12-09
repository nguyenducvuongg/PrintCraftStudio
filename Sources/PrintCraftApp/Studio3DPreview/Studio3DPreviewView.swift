import AppKit
import Foundation
import PrintCraft3DBridge
import PrintCraftCore
import SwiftUI

struct Studio3DPreviewView: View {
    @Bindable var store: StudioAppStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                honestBoundaryBanner
                environmentProbeCard
                geminiPrivacyGateCard
                roadmapOverviewCard
                openSource3DEnginesCard
            }
            .padding(22)
        }
        .task {
            await store.refresh3DEnvironment()
        }
    }

    private var honestBoundaryBanner: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "cube.transparent.fill")
                .font(.title)
                .foregroundStyle(.purple)
            VStack(alignment: .leading, spacing: 4) {
                Text(store.t("studio3d.title"))
                    .font(.title3.bold())
                Text(store.t("studio3d.banner"))
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.purple.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
    }

    private var environmentProbeCard: some View {
        let env = store.worker3DEnvironment
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(store.t("studio3d.envSection"))
                    .font(.headline)
                Spacer()
                Button {
                    Task { await store.refresh3DEnvironment() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }

            probeRow(store.t("studio3d.uvRuntime"), available: env?.isUvAvailable ?? false, detail: env?.uvPath)
            probeRow(
                store.t("studio3d.xcodeCpp"),
                available: env?.isXcodeCppAvailable ?? false,
                detail: env?.cxxCompilerPath
            )
            probeRow(store.t("studio3d.agyCli"), available: env?.isAgyCliAvailable ?? false, detail: env?.agyCliPath)

            if let sock = env?.socketPath {
                Text("Unix Socket (0600): \(sock)")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var geminiPrivacyGateCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(store.t("studio3d.geminiSection"))
                .font(.headline)

            Picker(store.t("studio3d.connectorMode"), selection: $store.preferences.geminiConnectorMode) {
                Text("Disabled (Local Only)").tag(GeminiConnectorMode.disabled)
                Text("Google One AI Pro (agy CLI)").tag(GeminiConnectorMode.agyGoogleOnePro)
                Text("Gemini API Key (macOS Keychain)").tag(GeminiConnectorMode.geminiApiKey)
            }
            .pickerStyle(.segmented)

            HStack {
                Text(store.preferences.confirmedAgyBinaryPath ?? "—")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                Spacer()
                Button(store.t("studio3d.chooseAgy")) {
                    selectAgyBinary()
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(PrintStylePreset.allCases, id: \.self) { preset in
                        Text(preset.rawValue)
                            .font(.caption2.monospaced())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(.quaternary, in: Capsule())
                    }
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var roadmapOverviewCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(store.t("studio3d.roadmap5Step"))
                .font(.subheadline.bold())
            Text(Studio3DStep.allCases.map { "Step \($0.rawValue)" }.joined(separator: " → "))
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)

            Divider()

            Text(store.t("studio3d.roadmapLite4Step"))
                .font(.subheadline.bold())
            Text(
                "Views: \(OrthoCameraView.allCases.map(\.rawValue).joined(separator: " / ")) • "
                    + "Shading: \(ViewportShadingMode.allCases.map(\.rawValue).joined(separator: " / "))"
            )
            .font(.caption.monospaced())
            .foregroundStyle(.secondary)

            Divider()

            Text(store.t("studio3d.roadmapManifold"))
                .font(.subheadline.bold())
            Text(
                "Connectors: \(ConnectorKind.allCases.map(\.rawValue).joined(separator: ", ")) • "
                    + "Joints: \(JointKind.allCases.map(\.rawValue).joined(separator: ", "))"
            )
            .font(.caption.monospaced())
            .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var openSource3DEnginesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(store.t("hub.category3D"))
                .font(.headline)
            ForEach(OpenSourceMacOS3DModelCatalog.allModels) { spec in
                HStack {
                    Text(spec.displayName)
                        .font(.subheadline)
                    if spec.isRecommendedDefault {
                        Text("Default")
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.18), in: Capsule())
                    }
                    Spacer()
                    Text("\(spec.estimatedDownloadMb) MB • \(Int(spec.estimatedPeakRamGb)) GB RAM")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 3)
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func probeRow(_ title: String, available: Bool, detail: String?) -> some View {
        HStack {
            Image(systemName: available ? "checkmark.circle.fill" : "circle.dashed")
                .foregroundStyle(available ? .green : .secondary)
            Text(title)
                .font(.subheadline)
            Spacer()
            Text(detail ?? (available ? store.t("studio3d.available") : store.t("studio3d.missing")))
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }

    private func selectAgyBinary() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard GeminiConnectorPolicy.isValidConfirmedAgyBinaryPath(url.path) else {
            store.errorBanner = "Selected binary is not a valid executable named 'agy'."
            return
        }
        store.preferences.confirmedAgyBinaryPath = url.path
        Task { await store.refresh3DEnvironment() }
    }
}
