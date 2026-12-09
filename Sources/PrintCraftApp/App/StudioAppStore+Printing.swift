import Foundation
import PrintCraft2DEngine
import PrintCraftCore
import PrintCraftShop

extension StudioAppStore {
    func exportPdf(to outputURL: URL, applyPrinterCalibration: Bool) async {
        guard !layoutResult.sheets.isEmpty, let aggregate = activeOrder else { return }
        let itemsMap = Dictionary(uniqueKeysWithValues: aggregate.items.map { ($0.id, $0) })
        let targetPrinter = printers.first(where: { $0.id == aggregate.order.targetPrinterId }) ?? printers.first
        let options = PdfRenderOptions(
            config: layoutConfig,
            orderLabel: aggregate.order.orderCode,
            iccProfilesDirectory: storagePaths.profilesDir.appendingPathComponent("icc", isDirectory: true)
        )
        exportProgress = 0.0
        do {
            let summary = try await StreamingPdfExporter(renderOptions: options).exportLayoutToPdf(
                layout: layoutResult,
                itemsById: itemsMap,
                resolvedSourceURLs: effectivePrintSourceURLs(for: aggregate.items),
                printerConfig: targetPrinter,
                applyPrinterCalibration: applyPrinterCalibration,
                outputPdfURL: outputURL,
                targetDpi: targetPrinter?.defaultResolutionDpi ?? 300
            ) { progress in
                Task { @MainActor [weak self] in
                    self?.exportProgress = progress.fractionCompleted
                }
            }
            exportProgress = nil
            statusBanner = lang == .vietnamese
                ? "Đã xuất \(summary.pageCount) tờ PDF 300 DPI: \(outputURL.lastPathComponent)"
                : "Exported \(summary.pageCount) sheets at 300 DPI: \(outputURL.lastPathComponent)"
        } catch {
            exportProgress = nil
            errorBanner = error.localizedDescription
        }
        await refreshResourceTelemetry()
    }

    func prepareDirectPrint(copies: Int) async {
        guard !layoutResult.sheets.isEmpty, let aggregate = activeOrder else { return }
        let printer = printers.first(where: { $0.id == aggregate.order.targetPrinterId })
            ?? printers.first
            ?? PrinterConfiguration(
                printerName: systemPrinters.first?.printerName ?? "Default Printer",
                driverName: systemPrinters.first?.printerName ?? "Default"
            )
        let spoolURL = storagePaths.tempRendersDir.appendingPathComponent("print_\(aggregate.order.id).pdf")
        await exportPdf(to: spoolURL, applyPrinterCalibration: false)
        guard FileManager.default.fileExists(atPath: spoolURL.path) else { return }
        let paperDims = layoutResult.sheets.first?.paperDimensionsMm ?? SizeMm(width: 210, height: 297)
        let validated = DirectPrintManager().makeValidatedPrintInfo(
            printerConfig: printer,
            paperDimensionsMm: paperDims,
            isTestSheet: false,
            copies: copies
        )
        pendingPrintJob = PendingDirectPrintJob(
            pdfURL: spoolURL,
            printer: printer,
            copies: copies,
            metadata: validated.metadata
        )
    }

    func executeDirectPrint(_ job: PendingDirectPrintJob, isTrialSheet: Bool) async {
        pendingPrintJob = nil
        do {
            try await DirectPrintManager().printLayout(
                pdfURL: job.pdfURL,
                printerConfig: job.printer,
                isTestSheet: isTrialSheet,
                copies: isTrialSheet ? 1 : job.copies
            )
            statusBanner = isTrialSheet ? t("print.print1TrialFirst") : t("print.confirmPrintAll")
        } catch {
            errorBanner = error.localizedDescription
        }
    }

    func effectivePrintSourceURLs(for items: [OrderPhotoItem]) -> [String: URL] {
        var urls = resolvedSourceURLs
        for item in items where item.aiEnhanced {
            if let rel = item.enhancedCacheRelPath {
                let enhancedURL = storagePaths.aiTempDir.appendingPathComponent(rel)
                if FileManager.default.fileExists(atPath: enhancedURL.path) {
                    urls[item.id] = enhancedURL
                }
            }
        }
        return urls
    }
}
