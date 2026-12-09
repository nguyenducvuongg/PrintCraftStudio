import AppKit
import Foundation
import PrintCraft2DEngine
import PrintCraftCore
import SwiftUI
import UniformTypeIdentifiers

struct LayoutConfigSidebarView: View {
    @Bindable var store: StudioAppStore
    @State private var customPaperWidthMm: Double = 130.0
    @State private var customPaperHeightMm: Double = 190.0
    @State private var presetNameDraft: String = ""
    @State private var printCopies: Int = 1

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                paperAndModeSection
                Divider()
                photoSizeAndBorderSection
                Divider()
                SelectedItemAndAddonSection(store: store)
                Divider()
                marginsAndBleedSection
                Divider()
                cutLinesSection
                Divider()
                outputActionsSection
            }
            .padding(12)
        }
    }

    private var paperAndModeSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(store.t("config.paperSection"))
                .font(.headline)

            Picker(store.t("config.paperSize"), selection: paperBinding) {
                ForEach(PaperSize.allCases, id: \.self) { size in
                    Text(AppL10n.paperSizeLabel(size, store.lang)).tag(size)
                }
            }

            if store.layoutConfig.paperSize == .custom {
                HStack {
                    unitField(store.t("config.customWidthMm"), mmValue: customWidthBinding)
                    unitField(store.t("config.customHeightMm"), mmValue: customHeightBinding)
                }
                HStack {
                    TextField(store.t("config.presetName"), text: $presetNameDraft)
                        .textFieldStyle(.roundedBorder)
                    Button(store.t("config.saveCustomPreset")) {
                        let widthMm = store.layoutConfig.customPaperDimensionsMm?.width ?? customPaperWidthMm
                        let heightMm = store.layoutConfig.customPaperDimensionsMm?.height ?? customPaperHeightMm
                        let name = presetNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                        let fallbackName = "Custom \(Int(widthMm))x\(Int(heightMm))"
                        let preset = PrintPreset(
                            presetName: name.isEmpty ? fallbackName : name,
                            paperSize: .custom,
                            customPaperWidthMm: widthMm,
                            customPaperHeightMm: heightMm,
                            photoWidthMm: store.defaultPhotoWidthMm,
                            photoHeightMm: store.defaultPhotoHeightMm,
                            gapBetweenPhotosMm: store.layoutConfig.gapBetweenPhotosMm,
                            marginTopMm: store.layoutConfig.marginMm.top,
                            marginBottomMm: store.layoutConfig.marginMm.bottom,
                            marginLeftMm: store.layoutConfig.marginMm.left,
                            marginRightMm: store.layoutConfig.marginMm.right,
                            bleedMarginMm: store.layoutConfig.bleedMarginMm,
                            hasCutLines: store.layoutConfig.hasCutLines,
                            cutLineStyle: store.layoutConfig.cutLineStyle,
                            cutLineThicknessPt: store.layoutConfig.cutLineThicknessPt,
                            cutLineContrastMode: store.layoutConfig.cutLineContrastMode,
                            manualCutOptimization: store.layoutConfig.manualCutOptimization,
                            showMarginCutLabels: store.layoutConfig.showMarginCutLabels
                        )
                        Task { await store.savePreset(preset) }
                    }
                    .controlSize(.small)
                }
            }

            Picker(store.t("config.layoutMode"), selection: layoutModeBinding) {
                ForEach(LayoutMode.allCases, id: \.self) { mode in
                    Text(AppL10n.layoutModeLabel(mode, store.lang)).tag(mode)
                }
            }

            if store.layoutConfig.layoutMode == .batch {
                batchControls
            }
        }
    }

    private var batchControls: some View {
        HStack {
            Button(store.t("config.mode.batch")) {
                Task { await store.createBatchCollectOrder() }
            }
            .controlSize(.small)
            if store.activeOrder?.order.isInternalBatchRun == true {
                Button(store.t("config.markBatchOriginPrinted")) {
                    Task { await store.markBatchOriginOrdersPrinted() }
                }
                .controlSize(.small)
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private var photoSizeAndBorderSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(store.t("config.photoSize"))
                .font(.headline)

            HStack {
                unitField(store.t("config.photoWidthMm"), mmValue: photoWidthBinding)
                unitField(store.t("config.photoHeightMm"), mmValue: photoHeightBinding)
            }

            Toggle(store.t("config.allowRotation"), isOn: rotationBinding)

            Picker(store.t("config.borderStyle"), selection: borderStyleBinding) {
                ForEach(BorderStyle.allCases, id: \.self) { style in
                    Text(AppL10n.borderStyleLabel(style, store.lang)).tag(style)
                }
            }

            Button(store.t("config.polaroidToggle")) {
                let current = store.activeOrder?.items.first?.borderStyle ?? .none
                let next: BorderStyle = current == .thickBase ? .thin : .thickBase
                store.updateAllItemsDimensionsAndBorder(
                    widthMm: store.defaultPhotoWidthMm,
                    heightMm: store.defaultPhotoHeightMm,
                    border: next
                )
            }
            .controlSize(.small)

            HStack {
                Text(store.t("config.cornerRadiusMm"))
                    .font(.caption)
                Spacer()
                let cornerUnit = store.preferences.measurementDisplayUnit
                Text(AppL10n.formatLength(cornerRadiusBinding.wrappedValue, unit: cornerUnit))
                    .font(.caption.monospacedDigit())
            }
            Slider(value: cornerRadiusBinding, in: 0.0...15.0, step: 0.5)
        }
    }

    private var marginsAndBleedSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(store.t("config.marginsAndGaps"))
                .font(.headline)

            HStack {
                unitField(store.t("config.gapMm"), mmValue: gapBinding)
                unitField(store.t("config.bleedMm"), mmValue: bleedBinding)
            }
            HStack {
                unitField(store.t("config.marginTop"), mmValue: marginTopBinding)
                unitField(store.t("config.marginBottom"), mmValue: marginBottomBinding)
            }
            HStack {
                unitField(store.t("config.marginLeft"), mmValue: marginLeftBinding)
                unitField(store.t("config.marginRight"), mmValue: marginRightBinding)
            }
        }
    }

    private var cutLinesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(store.t("config.cutLinesSection"))
                .font(.headline)

            Toggle(store.t("config.hasCutLines"), isOn: hasCutLinesBinding)

            if store.layoutConfig.hasCutLines {
                Picker(store.t("config.cutStyle"), selection: cutStyleBinding) {
                    ForEach(CutLineStyle.allCases, id: \.self) { style in
                        Text(AppL10n.cutStyleLabel(style, store.lang)).tag(style)
                    }
                }
                Picker(store.t("config.cutContrast"), selection: cutContrastBinding) {
                    Text(store.t("config.cutContrast.dualTone")).tag(CutLineContrastMode.highContrastDualTone)
                    Text(store.t("config.cutContrast.darkGray")).tag(CutLineContrastMode.darkGray)
                }
                HStack {
                    Text(store.t("config.cutThicknessPt"))
                        .font(.caption)
                    Spacer()
                    Text(String(format: "%.2f pt", store.layoutConfig.cutLineThicknessPt))
                        .font(.caption.monospacedDigit())
                }
                Slider(value: cutThicknessBinding, in: 0.25...1.0, step: 0.05)
                Toggle(store.t("config.manualCutOpt"), isOn: manualCutOptBinding)
                Toggle(store.t("config.showMarginLabels"), isOn: marginLabelsBinding)
            }

            Toggle(store.t("config.suggestGifts"), isOn: giftSuggestBinding)
        }
    }

    private var outputActionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(store.t("print.applyCalibrationToPdf"), isOn: applyCalibrationBinding)
                .font(.caption)

            Stepper("\(store.t("print.copies")): \(printCopies)", value: $printCopies, in: 1...500)
                .font(.caption)

            HStack {
                Button(store.t("config.exportPdf")) {
                    savePdfWithPanel()
                }
                .buttonStyle(.borderedProminent)
                .disabled(store.layoutResult.sheets.isEmpty)

                Button(store.t("config.directPrint")) {
                    Task { await store.prepareDirectPrint(copies: printCopies) }
                }
                .disabled(store.layoutResult.sheets.isEmpty)
            }
        }
    }
}

private extension LayoutConfigSidebarView {
    func unitField(_ title: String, mmValue: Binding<Double>) -> some View {
        let divisor = store.preferences.measurementDisplayUnit.millimetersPerUnit
        let displayBinding = Binding<Double>(
            get: { mmValue.wrappedValue / divisor },
            set: { mmValue.wrappedValue = max(0.0, $0 * divisor) }
        )
        return VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            TextField("", value: displayBinding, format: .number.precision(.fractionLength(0...2)))
                .textFieldStyle(.roundedBorder)
        }
    }

    var paperBinding: Binding<PaperSize> {
        Binding(
            get: { store.layoutConfig.paperSize },
            set: { newSize in
                store.layoutConfig.paperSize = newSize
                if newSize == .custom && store.layoutConfig.customPaperDimensionsMm == nil {
                    store.layoutConfig.customPaperDimensionsMm = SizeMm(
                        width: customPaperWidthMm, height: customPaperHeightMm
                    )
                }
                store.syncOrderLayoutSettings()
            }
        )
    }

    var customWidthBinding: Binding<Double> {
        Binding(
            get: { store.layoutConfig.customPaperDimensionsMm?.width ?? customPaperWidthMm },
            set: { val in
                let clamped = min(1500.0, max(10.0, val))
                let existingH = store.layoutConfig.customPaperDimensionsMm?.height ?? customPaperHeightMm
                customPaperWidthMm = clamped
                customPaperHeightMm = existingH
                store.layoutConfig.customPaperDimensionsMm = SizeMm(width: clamped, height: existingH)
                store.syncOrderLayoutSettings()
            }
        )
    }

    var customHeightBinding: Binding<Double> {
        Binding(
            get: { store.layoutConfig.customPaperDimensionsMm?.height ?? customPaperHeightMm },
            set: { val in
                let clamped = min(1500.0, max(10.0, val))
                let existingW = store.layoutConfig.customPaperDimensionsMm?.width ?? customPaperWidthMm
                customPaperWidthMm = existingW
                customPaperHeightMm = clamped
                store.layoutConfig.customPaperDimensionsMm = SizeMm(width: existingW, height: clamped)
                store.syncOrderLayoutSettings()
            }
        )
    }

    var layoutModeBinding: Binding<LayoutMode> {
        Binding(
            get: { store.layoutConfig.layoutMode },
            set: { mode in
                store.layoutConfig.layoutMode = mode
                store.syncOrderLayoutSettings()
            }
        )
    }

    var photoWidthBinding: Binding<Double> {
        Binding(
            get: { store.defaultPhotoWidthMm },
            set: { val in
                store.updateAllItemsDimensionsAndBorder(
                    widthMm: max(5.0, min(1500.0, val)),
                    heightMm: store.defaultPhotoHeightMm
                )
            }
        )
    }

    var photoHeightBinding: Binding<Double> {
        Binding(
            get: { store.defaultPhotoHeightMm },
            set: { val in
                store.updateAllItemsDimensionsAndBorder(
                    widthMm: store.defaultPhotoWidthMm,
                    heightMm: max(5.0, min(1500.0, val))
                )
            }
        )
    }

    var rotationBinding: Binding<Bool> {
        Binding(
            get: { store.layoutConfig.allowRotation },
            set: { store.layoutConfig.allowRotation = $0; store.recomputeLayout() }
        )
    }

    var borderStyleBinding: Binding<BorderStyle> {
        Binding(
            get: { store.activeOrder?.items.first?.borderStyle ?? .none },
            set: { style in
                store.updateAllItemsDimensionsAndBorder(
                    widthMm: store.defaultPhotoWidthMm,
                    heightMm: store.defaultPhotoHeightMm,
                    border: style
                )
            }
        )
    }

    var cornerRadiusBinding: Binding<Double> {
        Binding(
            get: { store.activeOrder?.items.first?.cornerRadiusMm ?? 0.0 },
            set: { radius in
                store.updateAllItemsDimensionsAndBorder(
                    widthMm: store.defaultPhotoWidthMm,
                    heightMm: store.defaultPhotoHeightMm,
                    cornerRadiusMm: radius
                )
            }
        )
    }

    var gapBinding: Binding<Double> {
        Binding(
            get: { store.layoutConfig.gapBetweenPhotosMm },
            set: { store.layoutConfig.gapBetweenPhotosMm = min(50.0, max(0.0, $0)); store.syncOrderLayoutSettings() }
        )
    }

    var bleedBinding: Binding<Double> {
        Binding(
            get: { store.layoutConfig.bleedMarginMm },
            set: { store.layoutConfig.bleedMarginMm = min(20.0, max(0.0, $0)); store.syncOrderLayoutSettings() }
        )
    }

    var marginTopBinding: Binding<Double> {
        Binding(
            get: { store.layoutConfig.marginMm.top },
            set: { store.layoutConfig.marginMm.top = min(100.0, max(0.0, $0)); store.syncOrderLayoutSettings() }
        )
    }

    var marginBottomBinding: Binding<Double> {
        Binding(
            get: { store.layoutConfig.marginMm.bottom },
            set: { store.layoutConfig.marginMm.bottom = min(100.0, max(0.0, $0)); store.syncOrderLayoutSettings() }
        )
    }

    var marginLeftBinding: Binding<Double> {
        Binding(
            get: { store.layoutConfig.marginMm.left },
            set: { store.layoutConfig.marginMm.left = min(100.0, max(0.0, $0)); store.syncOrderLayoutSettings() }
        )
    }

    var marginRightBinding: Binding<Double> {
        Binding(
            get: { store.layoutConfig.marginMm.right },
            set: { store.layoutConfig.marginMm.right = min(100.0, max(0.0, $0)); store.syncOrderLayoutSettings() }
        )
    }

    var hasCutLinesBinding: Binding<Bool> {
        Binding(
            get: { store.layoutConfig.hasCutLines },
            set: { store.layoutConfig.hasCutLines = $0; store.syncOrderLayoutSettings() }
        )
    }

    var cutStyleBinding: Binding<CutLineStyle> {
        Binding(
            get: { store.layoutConfig.cutLineStyle },
            set: { store.layoutConfig.cutLineStyle = $0; store.syncOrderLayoutSettings() }
        )
    }

    var cutContrastBinding: Binding<CutLineContrastMode> {
        Binding(
            get: { store.layoutConfig.cutLineContrastMode },
            set: { store.layoutConfig.cutLineContrastMode = $0; store.syncOrderLayoutSettings() }
        )
    }

    var cutThicknessBinding: Binding<Double> {
        Binding(
            get: { store.layoutConfig.cutLineThicknessPt },
            set: { store.layoutConfig.cutLineThicknessPt = $0; store.syncOrderLayoutSettings() }
        )
    }

    var manualCutOptBinding: Binding<Bool> {
        Binding(
            get: { store.layoutConfig.manualCutOptimization },
            set: { store.layoutConfig.manualCutOptimization = $0; store.syncOrderLayoutSettings() }
        )
    }

    var marginLabelsBinding: Binding<Bool> {
        Binding(
            get: { store.layoutConfig.showMarginCutLabels },
            set: { store.layoutConfig.showMarginCutLabels = $0; store.syncOrderLayoutSettings() }
        )
    }

    var giftSuggestBinding: Binding<Bool> {
        Binding(
            get: { store.layoutConfig.suggestEmptySlotGifts },
            set: { store.layoutConfig.suggestEmptySlotGifts = $0; store.recomputeLayout() }
        )
    }

    var applyCalibrationBinding: Binding<Bool> {
        Binding(
            get: { store.activeOrder?.order.applyPrinterCalibrationToPdf ?? false },
            set: { store.syncOrderLayoutSettings(applyCalibrationToPdf: $0) }
        )
    }

    func savePdfWithPanel() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = "\(store.activeOrder?.order.orderCode ?? "PrintCraft")_300dpi.pdf"
        let applyCal = store.activeOrder?.order.applyPrinterCalibrationToPdf ?? false
        if panel.runModal() == .OK, let url = panel.url {
            Task { await store.exportPdf(to: url, applyPrinterCalibration: applyCal) }
        }
    }
}
