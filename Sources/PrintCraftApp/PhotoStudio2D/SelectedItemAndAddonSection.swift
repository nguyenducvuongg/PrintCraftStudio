import Foundation
import PrintCraftCore
import SwiftUI

struct SelectedItemAndAddonSection: View {
    @Bindable var store: StudioAppStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            selectedItemSection
            Divider()
            addonsSection
            Divider()
            printerTargetSection
        }
    }

    @ViewBuilder
    private var selectedItemSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(store.t("config.selectedItem"))
                .font(.headline)

            if let item = selectedItem {
                Text(item.sourcePathDisplay)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                HStack {
                    unitField(store.t("config.photoWidthMm"), mmValue: itemWidthBinding(item))
                    unitField(store.t("config.photoHeightMm"), mmValue: itemHeightBinding(item))
                }

                Stepper(
                    "\(store.t("config.itemQuantity")): \(item.quantity)",
                    value: itemQuantityBinding(item),
                    in: 1...500
                )
                .font(.caption)

                Picker(store.t("config.itemService"), selection: itemServiceBinding(item)) {
                    ForEach(store.services.filter { !$0.isAddon }) { svc in
                        Text(svc.name).tag(Optional(svc.id))
                    }
                }
                .font(.caption)
            } else {
                Text(store.t("config.noItemSelected"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var addonsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(store.t("config.addonsSection"))
                .font(.headline)

            ForEach(store.services.filter(\.isAddon)) { addonService in
                addonRow(for: addonService)
            }
        }
    }

    private var printerTargetSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Picker(store.t("config.targetPrinter"), selection: targetPrinterBinding) {
                Text(store.t("config.systemDefaultPrinter")).tag(String?.none)
                ForEach(store.printers) { printer in
                    Text(printer.printerName).tag(Optional(printer.id))
                }
            }
            .font(.caption)
        }
    }

    @ViewBuilder
    private func addonRow(for service: ServiceItem) -> some View {
        let existing = store.activeOrder?.addons.first(where: { $0.serviceItemId == service.id })
        let defaultQty = max(1, totalBillablePhotoCount)
        let isEnabled = existing != nil

        HStack {
            Toggle(
                "\(service.name) (\(service.unitPriceVnd) đ)",
                isOn: Binding(
                    get: { isEnabled },
                    set: { checked in
                        Task {
                            await store.setOrderAddon(
                                service: service,
                                enabled: checked,
                                quantity: existing?.quantity ?? defaultQty
                            )
                        }
                    }
                )
            )
            .font(.caption)
            Spacer()
            if let existing {
                Stepper(
                    "\(existing.quantity)",
                    value: Binding(
                        get: { existing.quantity },
                        set: { qty in
                            Task {
                                await store.setOrderAddon(service: service, enabled: true, quantity: qty)
                            }
                        }
                    ),
                    in: 1...2_000
                )
                .font(.caption2.monospacedDigit())
            }
        }
    }

    private var selectedItem: OrderPhotoItem? {
        guard let itemId = store.selectedItemId else { return nil }
        return store.activeOrder?.items.first(where: { $0.id == itemId })
    }

    private var totalBillablePhotoCount: Int {
        store.activeOrder?.items
            .filter { !$0.isGiftBonusSlot }
            .reduce(0) { $0 + $1.quantity } ?? 1
    }

    private func unitField(_ title: String, mmValue: Binding<Double>) -> some View {
        let divisor = store.preferences.measurementDisplayUnit.millimetersPerUnit
        let displayBinding = Binding<Double>(
            get: { mmValue.wrappedValue / divisor },
            set: { mmValue.wrappedValue = max(5.0, min(1500.0, $0 * divisor)) }
        )
        return VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            TextField("", value: displayBinding, format: .number.precision(.fractionLength(0...2)))
                .textFieldStyle(.roundedBorder)
        }
    }

    private func itemWidthBinding(_ item: OrderPhotoItem) -> Binding<Double> {
        Binding(
            get: { item.photoWidthMm },
            set: { newW in
                store.updateSelectedItemProperties(
                    itemId: item.id, photoWidthMm: newW, photoHeightMm: item.photoHeightMm,
                    quantity: item.quantity, serviceItemId: item.serviceItemId
                )
            }
        )
    }

    private func itemHeightBinding(_ item: OrderPhotoItem) -> Binding<Double> {
        Binding(
            get: { item.photoHeightMm },
            set: { newH in
                store.updateSelectedItemProperties(
                    itemId: item.id, photoWidthMm: item.photoWidthMm, photoHeightMm: newH,
                    quantity: item.quantity, serviceItemId: item.serviceItemId
                )
            }
        )
    }

    private func itemQuantityBinding(_ item: OrderPhotoItem) -> Binding<Int> {
        Binding(
            get: { item.quantity },
            set: { qty in
                store.updateSelectedItemProperties(
                    itemId: item.id, photoWidthMm: item.photoWidthMm, photoHeightMm: item.photoHeightMm,
                    quantity: qty, serviceItemId: item.serviceItemId
                )
            }
        )
    }

    private func itemServiceBinding(_ item: OrderPhotoItem) -> Binding<String?> {
        Binding(
            get: { item.serviceItemId ?? store.activeOrder?.order.primaryServiceId },
            set: { newSvcId in
                store.updateSelectedItemProperties(
                    itemId: item.id, photoWidthMm: item.photoWidthMm, photoHeightMm: item.photoHeightMm,
                    quantity: item.quantity, serviceItemId: newSvcId
                )
            }
        )
    }

    private var targetPrinterBinding: Binding<String?> {
        Binding(
            get: { store.activeOrder?.order.targetPrinterId },
            set: { newPrinterId in
                store.syncOrderLayoutSettings(targetPrinterId: .some(newPrinterId))
            }
        )
    }
}
