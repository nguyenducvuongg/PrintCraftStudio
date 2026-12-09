import AppKit
import Foundation
import PrintCraft2DEngine
import PrintCraftCore
import SwiftUI
import UniformTypeIdentifiers

struct PrinterCalibrationView: View {
    @Bindable var store: StudioAppStore
    @State private var selectedPrinterId: String?
    @State private var printerName: String = "Epson L8050"
    @State private var driverName: String = ""
    @State private var outputColorSpace: PrintColorSpace = .srgb
    @State private var iccRelPath: String?
    @State private var defaultDpi: Int = 300
    @State private var offsetTop: Double = 0.0
    @State private var offsetBottom: Double = 0.0
    @State private var offsetLeft: Double = 0.0
    @State private var offsetRight: Double = 0.0
    @State private var testPaperSize: PaperSize = .a4

    var body: some View {
        HSplitView {
            leftPrinterList
                .frame(minWidth: 250, idealWidth: 280)
            rightCalibrationForm
                .frame(minWidth: 440)
        }
    }

    private var leftPrinterList: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(store.t("printer.title"))
                    .font(.headline)
                Spacer()
                Button(store.t("printer.addPrinter")) {
                    selectedPrinterId = nil
                    printerName = "New Printer"
                    driverName = store.systemPrinters.first?.printerName ?? ""
                    outputColorSpace = .srgb
                    iccRelPath = nil
                    defaultDpi = 300
                    offsetTop = 0.0
                    offsetBottom = 0.0
                    offsetLeft = 0.0
                    offsetRight = 0.0
                }
                .controlSize(.small)
            }
            .padding(12)

            Divider()

            List(selection: $selectedPrinterId) {
                Section(store.t("printer.detectedMacPrinters")) {
                    ForEach(store.systemPrinters) { sys in
                        Button {
                            printerName = sys.printerName
                            driverName = sys.printerName
                        } label: {
                            HStack {
                                Image(systemName: "printer")
                                Text(sys.printerName)
                                Spacer()
                                if sys.isDefault {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }

                Section(store.t("printer.savePrinter")) {
                    ForEach(store.printers) { printer in
                        Text(printer.printerName)
                            .tag(printer.id)
                    }
                }
            }
            .onChange(of: selectedPrinterId) { _, newId in
                if let found = store.printers.first(where: { $0.id == newId }) {
                    loadPrinter(found)
                }
            }
        }
    }

    private var rightCalibrationForm: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(store.t("printer.title"))
                    .font(.title3.bold())

                identityAndColorCard
                calibrationCard

                HStack {
                    Spacer()
                    Button(store.t("printer.savePrinter")) {
                        let config = currentConfig()
                        Task {
                            await store.savePrinter(config)
                            selectedPrinterId = config.id
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding(22)
        }
    }

    private var identityAndColorCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(store.t("printer.name"))
                        .font(.caption)
                    TextField("", text: $printerName)
                        .textFieldStyle(.roundedBorder)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(store.t("printer.driver"))
                        .font(.caption)
                    TextField("", text: $driverName)
                        .textFieldStyle(.roundedBorder)
                }
            }

            HStack(spacing: 14) {
                Picker(store.t("printer.colorSpace"), selection: $outputColorSpace) {
                    Text("sRGB (Epson / Canon / DNP)").tag(PrintColorSpace.srgb)
                    Text("CMYK (ICC OutputIntent)").tag(PrintColorSpace.cmyk)
                }
                .frame(maxWidth: 280)

                Picker(store.t("printer.dpi"), selection: $defaultDpi) {
                    Text("300 DPI").tag(300)
                    Text("600 DPI").tag(600)
                    Text("1200 DPI").tag(1200)
                }
                .frame(maxWidth: 160)
            }

            HStack {
                Text("\(store.t("printer.iccProfile")): \(iccRelPath ?? "—")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button(store.t("printer.chooseIcc")) {
                    selectIccProfile()
                }
                if iccRelPath != nil {
                    Button(store.t("printer.clearIcc")) {
                        iccRelPath = nil
                    }
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var calibrationCard: some View {
        let evaluation = CalibrationTestSheetGenerator.evaluateCalibration(for: currentConfig())
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Picker(store.t("config.paperSize"), selection: $testPaperSize) {
                    Text("A4").tag(PaperSize.a4)
                    Text("A5").tag(PaperSize.a5)
                    Text("10×15").tag(PaperSize.p10x15)
                }
                .frame(width: 180)

                Button(store.t("printer.generateTestSheet")) {
                    generateTestSheet()
                }
                .buttonStyle(.borderedProminent)
            }

            HStack(spacing: 12) {
                offsetField(store.t("printer.offsetTop"), value: $offsetTop)
                offsetField(store.t("printer.offsetBottom"), value: $offsetBottom)
                offsetField(store.t("printer.offsetLeft"), value: $offsetLeft)
                offsetField(store.t("printer.offsetRight"), value: $offsetRight)
            }

            Text(
                "\(store.t("printer.computedShift")): "
                    + String(format: "dX = %.2f mm, dY = %.2f mm", evaluation.shiftMm.dxMm, evaluation.shiftMm.dyMm)
            )
            .font(.callout.monospacedDigit().bold())

            if evaluation.warnings.contains(.anisotropicFeedDrift) {
                Label(store.t("printer.anisotropicWarning"), systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func offsetField(_ title: String, value: Binding<Double>) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            TextField("0.0", value: value, format: .number.precision(.fractionLength(0...2)))
                .textFieldStyle(.roundedBorder)
        }
    }

    private func currentConfig() -> PrinterConfiguration {
        PrinterConfiguration(
            id: selectedPrinterId ?? "printer_\(UUID().uuidString.lowercased())",
            printerName: printerName,
            driverName: driverName.isEmpty ? printerName : driverName,
            iccProfileRelPath: iccRelPath,
            outputColorSpace: outputColorSpace,
            offsetTopMm: offsetTop,
            offsetBottomMm: offsetBottom,
            offsetLeftMm: offsetLeft,
            offsetRightMm: offsetRight,
            defaultResolutionDpi: defaultDpi
        )
    }

    private func loadPrinter(_ printer: PrinterConfiguration) {
        printerName = printer.printerName
        driverName = printer.driverName
        outputColorSpace = printer.outputColorSpace
        iccRelPath = printer.iccProfileRelPath
        defaultDpi = printer.defaultResolutionDpi
        offsetTop = printer.offsetTopMm
        offsetBottom = printer.offsetBottomMm
        offsetLeft = printer.offsetLeftMm
        offsetRight = printer.offsetRightMm
    }

    private func selectIccProfile() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        let iccType = UTType(filenameExtension: "icc") ?? .data
        let icmType = UTType(filenameExtension: "icm") ?? .data
        panel.allowedContentTypes = [iccType, icmType]
        guard panel.runModal() == .OK, let srcURL = panel.url else { return }
        do {
            _ = try ColorSyncSoftProofing.validateICCProfile(at: srcURL)
            let iccDir = store.storagePaths.profilesDir.appendingPathComponent("icc", isDirectory: true)
            try FileManager.default.createDirectory(at: iccDir, withIntermediateDirectories: true)
            let destURL = iccDir.appendingPathComponent(srcURL.lastPathComponent)
            if FileManager.default.fileExists(atPath: destURL.path) {
                try FileManager.default.removeItem(at: destURL)
            }
            try FileManager.default.copyItem(at: srcURL, to: destURL)
            iccRelPath = srcURL.lastPathComponent
        } catch {
            store.errorBanner = error.localizedDescription
        }
    }

    private func generateTestSheet() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = "PrintCraft_Calibration_15mm_\(testPaperSize.rawValue).pdf"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            _ = try DirectPrintManager().generateMarginCalibrationTestSheet(
                paperSize: testPaperSize,
                customPaperMm: nil,
                outputPdfURL: url
            )
            store.statusBanner = url.lastPathComponent
        } catch {
            store.errorBanner = error.localizedDescription
        }
    }
}
