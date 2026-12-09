import PrintCraftCore
import PrintCraftShop
import SwiftUI

struct ColorAdjustmentPanelView: View {
    @Bindable var store: StudioAppStore
    @Binding var brightness: Double
    @Binding var contrast: Double
    @Binding var temperature: Double
    @Binding var colorPreset: ColorPresetName

    var onSaveSingle: () -> Void
    var onApplyBatch: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(store.t("crop.colorSection"))
                .font(.headline)

            presetButtons

            adjustmentSlider(title: store.t("crop.brightness"), value: $brightness)
            adjustmentSlider(title: store.t("crop.contrast"), value: $contrast)
            adjustmentSlider(title: store.t("crop.temperature"), value: $temperature)

            Text(store.t("crop.nonDestructiveHint"))
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack {
                Button(store.t("crop.applyBatch")) {
                    onApplyBatch()
                }
                Spacer()
                Button(store.t("crop.applySingle")) {
                    onSaveSingle()
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private var presetButtons: some View {
        HStack(spacing: 6) {
            ForEach(ColorPresetName.allCases, id: \.self) { preset in
                Button {
                    colorPreset = preset
                } label: {
                    Text(AppL10n.colorPresetLabel(preset, store.lang))
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .tint(colorPreset == preset ? .accentColor : .secondary)
            }
        }
    }

    private func adjustmentSlider(title: String, value: Binding<Double>) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title)
                    .font(.caption)
                Spacer()
                Text("\(Int(value.wrappedValue.rounded()))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Slider(value: value, in: -100.0...100.0, step: 1.0)
        }
    }
}
