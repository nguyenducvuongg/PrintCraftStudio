import PrintCraftCore
import SwiftUI

struct NavigationShellView: View {
    @Bindable var store: StudioAppStore

    var body: some View {
        NavigationSplitView {
            sidebarContent
        } detail: {
            detailContent
        }
        .navigationSplitViewStyle(.balanced)
        .toolbar {
            toolbarContent
        }
        .sheet(isPresented: $store.showOnboarding) {
            OnboardingOverlayView(store: store)
                .environment(\.locale, AppL10n.locale(for: store.preferences.language))
                .preferredColorScheme(store.preferredColorScheme)
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(5))
                await store.refreshResourceTelemetry()
            }
        }
    }

    private var sidebarContent: some View {
        List(selection: $store.selectedDestination) {
            Section(store.t("app.title")) {
                ForEach(AppDestination.allCases) { destination in
                    Label(store.t(destination.localizationKey), systemImage: destination.symbolName)
                        .tag(destination)
                }
            }
        }
        .listStyle(.sidebar)
        .navigationSplitViewColumnWidth(min: 205, ideal: 230, max: 280)
    }

    @ViewBuilder
    private var detailContent: some View {
        VStack(spacing: 0) {
            bannerStrip
            switch store.selectedDestination {
            case .studio2D:
                PhotoWorkspaceView(store: store)
            case .kanban:
                KanbanBoardView(store: store)
            case .crm:
                CustomerCRMView(store: store)
            case .pricing:
                PricingConfigView(store: store)
            case .printers:
                PrinterCalibrationView(store: store)
            case .modelHub:
                UnifiedModelHubView(store: store)
            case .backup:
                StorageBackupSettingsView(store: store)
            case .studio3D:
                Studio3DPreviewView(store: store)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var bannerStrip: some View {
        if let err = store.errorBanner {
            bannerRow(text: err, tint: .red, symbol: "exclamationmark.triangle.fill")
        } else if let status = store.statusBanner {
            bannerRow(text: status, tint: .accentColor, symbol: "checkmark.circle.fill")
        }
    }

    private func bannerRow(text: String, tint: Color, symbol: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .foregroundStyle(tint)
            Text(text)
                .font(.callout)
                .lineLimit(2)
            Spacer()
            Button {
                store.clearBanners()
            } label: {
                Image(systemName: "xmark")
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(tint.opacity(0.12))
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .automatic) {
            resourceStatusBadge

            Picker(store.t("toolbar.unit"), selection: $store.preferences.measurementDisplayUnit) {
                Text("mm").tag(MeasurementUnit.mm)
                Text("cm").tag(MeasurementUnit.cm)
            }
            .pickerStyle(.segmented)
            .frame(width: 96)

            Picker(store.t("toolbar.language"), selection: $store.preferences.language) {
                Text("VI").tag(AppLanguage.vietnamese)
                Text("EN").tag(AppLanguage.english)
            }
            .pickerStyle(.segmented)
            .frame(width: 84)

            Picker(store.t("toolbar.theme"), selection: $store.preferences.appearanceMode) {
                Image(systemName: "circle.lefthalf.filled")
                    .help(store.t("toolbar.theme.system"))
                    .tag(AppearanceMode.system)
                Image(systemName: "sun.max")
                    .help(store.t("toolbar.theme.light"))
                    .tag(AppearanceMode.light)
                Image(systemName: "moon.fill")
                    .help(store.t("toolbar.theme.dark"))
                    .tag(AppearanceMode.dark)
            }
            .pickerStyle(.segmented)
            .frame(width: 112)

            Button {
                store.showOnboarding = true
            } label: {
                Label(store.t("toolbar.onboarding"), systemImage: "questionmark.circle")
            }

            if store.selectedDestination == .studio2D {
                Button {
                    store.showInspector.toggle()
                } label: {
                    Image(systemName: "sidebar.right")
                }
            }
        }
    }

    private var resourceStatusBadge: some View {
        HStack(spacing: 6) {
            Image(systemName: store.isLowPowerMode ? "leaf.fill" : "memorychip")
                .foregroundStyle(store.isLowPowerMode ? .orange : .secondary)
            Text(String(format: "%.0f MB", store.residentMemoryMb))
                .font(.caption.monospacedDigit())
            if store.isLowPowerMode {
                Text(store.t("toolbar.resource.lowpower"))
                    .font(.caption2)
                    .foregroundStyle(.orange)
            }
            Text("• ×\(store.recommendedConcurrency)")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(.quaternary, in: Capsule())
    }
}
