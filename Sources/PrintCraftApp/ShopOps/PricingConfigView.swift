import Foundation
import PrintCraftCore
import PrintCraftShop
import SwiftUI

struct PricingConfigView: View {
    @Bindable var store: StudioAppStore
    @State private var selectedTab: Int = 0
    @State private var newServiceName: String = ""
    @State private var newUnitPrice: Int64 = 3000
    @State private var newThreshold: Int = 50
    @State private var newTieredPrice: Int64 = 2500
    @State private var newIsAddon: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(store.t("pricing.title"))
                    .font(.title3.bold())
                Spacer()
                Picker("", selection: $selectedTab) {
                    Text(store.t("pricing.servicesTab")).tag(0)
                    Text(store.t("pricing.presetsTab")).tag(1)
                }
                .pickerStyle(.segmented)
                .frame(width: 320)
            }
            .padding(14)
            .background(.bar)

            Divider()

            if selectedTab == 0 {
                servicesPane
            } else {
                presetsPane
            }
        }
    }

    private var servicesPane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                newServiceForm
                Divider()
                ForEach(store.services) { service in
                    serviceRow(service)
                }
            }
            .padding(18)
        }
    }

    private var newServiceForm: some View {
        HStack(spacing: 10) {
            TextField(store.t("pricing.addService"), text: $newServiceName)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 200)

            TextField(store.t("pricing.unitPrice"), value: $newUnitPrice, format: .number)
                .textFieldStyle(.roundedBorder)
                .frame(width: 100)

            TextField(store.t("pricing.threshold"), value: $newThreshold, format: .number)
                .textFieldStyle(.roundedBorder)
                .frame(width: 70)

            TextField(store.t("pricing.tieredPrice"), value: $newTieredPrice, format: .number)
                .textFieldStyle(.roundedBorder)
                .frame(width: 100)

            Toggle(store.t("pricing.addonBadge"), isOn: $newIsAddon)

            Button(store.t("pricing.addService")) {
                let trimmed = newServiceName.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { return }
                let item = ServiceItem(
                    name: trimmed,
                    applicableKind: .photo2D,
                    pricingUnit: .perPhoto,
                    unitPriceVnd: newUnitPrice,
                    tieredPriceThreshold: newIsAddon ? nil : newThreshold,
                    tieredUnitPriceVnd: newIsAddon ? nil : newTieredPrice,
                    isAddon: newIsAddon
                )
                Task {
                    await store.saveService(item)
                    newServiceName = ""
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
    }

    private func serviceRow(_ service: ServiceItem) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(service.name)
                        .font(.subheadline.bold())
                    if service.isAddon {
                        Text(store.t("pricing.addonBadge"))
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.purple.opacity(0.15), in: Capsule())
                    }
                }
                Text(
                    AppL10n.formatDimensions(
                        widthMm: service.defaultPhotoWidthMm,
                        heightMm: service.defaultPhotoHeightMm,
                        unit: store.preferences.measurementDisplayUnit
                    )
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(ReceiptFormatter.formatVnd(service.unitPriceVnd))
                    .font(.subheadline.monospacedDigit().bold())
                if let threshold = service.tieredPriceThreshold,
                   let tiered = service.tieredUnitPriceVnd {
                    Text("≥\(threshold): \(ReceiptFormatter.formatVnd(tiered))")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
            }
        }
        .padding(12)
        .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 10))
    }

    private var presetsPane: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                ForEach(store.presets) { preset in
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(preset.presetName)
                                .font(.subheadline.bold())
                            Text(
                                "\(AppL10n.paperSizeLabel(preset.paperSize, store.lang)) • "
                                    + "\(Int(preset.photoWidthMm))×\(Int(preset.photoHeightMm)) mm • "
                                    + "\(AppL10n.cutStyleLabel(preset.cutLineStyle, store.lang))"
                            )
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button(store.t("workflow.selectPreset")) {
                            store.applyPreset(preset)
                            store.selectedDestination = .studio2D
                            store.activeStep = .configure
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    }
                    .padding(12)
                    .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 10))
                }
            }
            .padding(18)
        }
    }
}
