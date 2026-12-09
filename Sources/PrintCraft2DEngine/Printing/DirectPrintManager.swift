import AppKit
import CoreGraphics
import Foundation
import PDFKit
import PrintCraftCore

/// Descriptor of an installed macOS print queue returned by `DirectPrintServiceProtocol`.
public struct SystemPrinterDescriptor: Sendable, Codable, Equatable, Hashable, Identifiable {
    public let id: String
    public let printerName: String
    public let typeDescription: String
    public let isDefault: Bool

    public init(id: String, printerName: String, typeDescription: String, isDefault: Bool) {
        self.id = id
        self.printerName = printerName
        self.typeDescription = typeDescription
        self.isDefault = isDefault
    }
}

/// Execution mode for `DirectPrintManager.printLayout(...)` supporting live printing and headless testing.
public enum PrintExecutionMode: Sendable, Equatable {
    case systemPrintPanel(showsPrintPanel: Bool, showsProgressPanel: Bool)
    case saveToPdfURL(URL)
    case dryRunValidation
}

/// Sendable metadata produced by `DirectPrintManager.makeValidatedPrintInfo(...)`.
public struct DirectPrintJobMetadata: Sendable, Codable, Equatable, Hashable {
    public let printerName: String
    public let paperDimensionsMm: SizeMm
    public let appliedShiftMm: CalibrationShiftMm
    public let calibrationWarnings: [CalibrationWarning]
    public let requiresSingleSheetTrialReminder: Bool
    public let trialReminderMessage: String
    public let effectiveCopies: Int

    public init(
        printerName: String,
        paperDimensionsMm: SizeMm,
        appliedShiftMm: CalibrationShiftMm,
        calibrationWarnings: [CalibrationWarning],
        requiresSingleSheetTrialReminder: Bool,
        trialReminderMessage: String,
        effectiveCopies: Int
    ) {
        self.printerName = printerName
        self.paperDimensionsMm = paperDimensionsMm
        self.appliedShiftMm = appliedShiftMm
        self.calibrationWarnings = calibrationWarnings
        self.requiresSingleSheetTrialReminder = requiresSingleSheetTrialReminder
        self.trialReminderMessage = trialReminderMessage
        self.effectiveCopies = effectiveCopies
    }
}

/// Validated AppKit `NSPrintInfo` paired with `DirectPrintJobMetadata` enforcing 1:1 mm printing.
public struct ValidatedPrintConfiguration {
    public let printInfo: NSPrintInfo
    public let metadata: DirectPrintJobMetadata

    public init(printInfo: NSPrintInfo, metadata: DirectPrintJobMetadata) {
        self.printInfo = printInfo
        self.metadata = metadata
    }
}

/// Errors thrown while calibrating or submitting direct print jobs.
public enum DirectPrintError: Error, Sendable, Equatable, LocalizedError {
    case unreadablePdf(URL)
    case passwordProtectedPdf(URL)
    case emptyPdf(URL)
    case invalidPaperDimensions
    case calibrationPdfWriteFailed(URL)
    case printOperationCreationFailed
    case printOperationFailed(printerName: String)
    case cancelledByTrialReminder

    public var errorDescription: String? {
        switch self {
        case .unreadablePdf(let url):
            return "Could not open PDF document for printing at '\(url.path)'."
        case .passwordProtectedPdf(let url):
            return "Cannot print password-protected PDF '\(url.lastPathComponent)'."
        case .emptyPdf(let url):
            return "PDF '\(url.lastPathComponent)' contains zero pages."
        case .invalidPaperDimensions:
            return "PDF page dimensions must be finite and positive."
        case .calibrationPdfWriteFailed(let url):
            return "Failed to write calibrated spool PDF at '\(url.path)'."
        case .printOperationCreationFailed:
            return "Could not initialize NSPrintOperation for document."
        case .printOperationFailed(let printerName):
            return "Print operation failed or was cancelled on '\(printerName)'."
        case .cancelledByTrialReminder:
            return "Print job paused by 1-sheet trial confirmation reminder."
        }
    }
}

/// Contract defined in `RenderAndPrintContract.md` for macOS 1:1 direct printing & test sheets.
public protocol DirectPrintServiceProtocol: Sendable {
    func listSystemPrinters() -> [SystemPrinterDescriptor]
    func printLayout(
        pdfURL: URL,
        printerConfig: PrinterConfiguration,
        isTestSheet: Bool,
        copies: Int
    ) async throws
    func generateMarginCalibrationTestSheet(
        paperSize: PaperSize,
        customPaperMm: SizeMm?,
        outputPdfURL: URL
    ) throws -> URL
}

/// Direct 1:1 macOS printing manager locking `scalingFactor = 1.0`, `.clip` pagination, and rigid 4-edge shifts.
public struct DirectPrintManager: DirectPrintServiceProtocol {
    public static let trialReminderText =
        "Khuyen nghi in thu 1 to mau de kiem tra kich thuoc 1:1 mm va mau sac truoc khi in hang loat."

    private let executionMode: PrintExecutionMode
    private let trialConfirmationHandler: (@Sendable (DirectPrintJobMetadata) async -> Bool)?

    public init(
        executionMode: PrintExecutionMode = .systemPrintPanel(showsPrintPanel: true, showsProgressPanel: true),
        trialConfirmationHandler: (@Sendable (DirectPrintJobMetadata) async -> Bool)? = nil
    ) {
        self.executionMode = executionMode
        self.trialConfirmationHandler = trialConfirmationHandler
    }

    public func listSystemPrinters() -> [SystemPrinterDescriptor] {
        let defaultName = NSPrintInfo.defaultPrinter?.name
        return NSPrinter.printerNames.sorted().map { name in
            let typeDesc = NSPrinter(name: name)?.type.rawValue ?? ""
            return SystemPrinterDescriptor(
                id: name,
                printerName: name,
                typeDescription: typeDesc,
                isDefault: name == defaultName
            )
        }
    }

    public func generateMarginCalibrationTestSheet(
        paperSize: PaperSize,
        customPaperMm: SizeMm? = nil,
        outputPdfURL: URL
    ) throws -> URL {
        try CalibrationTestSheetGenerator.generate(
            paperSize: paperSize,
            customPaperMm: customPaperMm,
            outputPdfURL: outputPdfURL
        )
    }

    /// Builds an isolated `NSPrintInfo` with `scalingFactor = 1.0`, `.clip` pagination, and zero margins.
    public func makeValidatedPrintInfo(
        printerConfig: PrinterConfiguration,
        paperDimensionsMm: SizeMm,
        isTestSheet: Bool,
        copies: Int
    ) -> ValidatedPrintConfiguration {
        let metadata = makeJobMetadata(
            printerConfig: printerConfig,
            paperDimensionsMm: paperDimensionsMm,
            isTestSheet: isTestSheet,
            copies: copies
        )
        let printInfo = NSPrintInfo(dictionary: [:])
        if let printer = NSPrinter(name: printerConfig.printerName) ?? NSPrinter(name: printerConfig.driverName) {
            printInfo.printer = printer
        }

        let targetSizePt = NSSize(
            width: UnitConverter.mmToPt(paperDimensionsMm.width),
            height: UnitConverter.mmToPt(paperDimensionsMm.height)
        )
        printInfo.orientation = paperDimensionsMm.width > paperDimensionsMm.height ? .landscape : .portrait
        printInfo.paperSize = targetSizePt
        if abs(printInfo.paperSize.width - targetSizePt.width) > 0.5 ||
            abs(printInfo.paperSize.height - targetSizePt.height) > 0.5 {
            printInfo.paperSize = targetSizePt
        }

        printInfo.leftMargin = 0.0
        printInfo.rightMargin = 0.0
        printInfo.topMargin = 0.0
        printInfo.bottomMargin = 0.0
        printInfo.isHorizontallyCentered = false
        printInfo.isVerticallyCentered = false
        printInfo.horizontalPagination = .clip
        printInfo.verticalPagination = .clip
        printInfo.scalingFactor = 1.0

        printInfo.dictionary()[NSPrintInfo.AttributeKey.copies] = metadata.effectiveCopies
        printInfo.dictionary()[NSPrintInfo.AttributeKey.allPages] = true

        return ValidatedPrintConfiguration(printInfo: printInfo, metadata: metadata)
    }

    public func printLayout(
        pdfURL: URL,
        printerConfig: PrinterConfiguration,
        isTestSheet: Bool,
        copies: Int
    ) async throws {
        let firstPageSizeMm = try inspectFirstPageDimensionsMm(at: pdfURL)
        let metadata = makeJobMetadata(
            printerConfig: printerConfig,
            paperDimensionsMm: firstPageSizeMm,
            isTestSheet: isTestSheet,
            copies: copies
        )

        if metadata.requiresSingleSheetTrialReminder, let handler = trialConfirmationHandler {
            let proceed = await handler(metadata)
            guard proceed else {
                throw DirectPrintError.cancelledByTrialReminder
            }
        }

        switch executionMode {
        case .dryRunValidation:
            _ = makeValidatedPrintInfo(
                printerConfig: printerConfig,
                paperDimensionsMm: firstPageSizeMm,
                isTestSheet: isTestSheet,
                copies: copies
            )
        case .saveToPdfURL(let destinationURL):
            try writeCalibratedSpoolPdf(
                sourcePdfURL: pdfURL,
                destinationURL: destinationURL,
                shiftMm: metadata.appliedShiftMm
            )
            _ = makeValidatedPrintInfo(
                printerConfig: printerConfig,
                paperDimensionsMm: firstPageSizeMm,
                isTestSheet: isTestSheet,
                copies: copies
            )
        case .systemPrintPanel(let showsPrintPanel, let showsProgressPanel):
            try await spoolViaSystemPrintPanel(
                pdfURL: pdfURL,
                printerConfig: printerConfig,
                metadata: metadata,
                isTestSheet: isTestSheet,
                copies: copies,
                showsPrintPanel: showsPrintPanel,
                showsProgressPanel: showsProgressPanel
            )
        }
    }
}

private extension DirectPrintManager {
    func spoolViaSystemPrintPanel(
        pdfURL: URL,
        printerConfig: PrinterConfiguration,
        metadata: DirectPrintJobMetadata,
        isTestSheet: Bool,
        copies: Int,
        showsPrintPanel: Bool,
        showsProgressPanel: Bool
    ) async throws {
        let tempSpoolURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("printcraft_spool_\(UUID().uuidString).pdf")
        defer { try? FileManager.default.removeItem(at: tempSpoolURL) }
        try writeCalibratedSpoolPdf(
            sourcePdfURL: pdfURL,
            destinationURL: tempSpoolURL,
            shiftMm: metadata.appliedShiftMm
        )
        let jobTitle = pdfURL.deletingPathExtension().lastPathComponent
        try await runMainActorPrintOperation(
            spoolURL: tempSpoolURL,
            jobTitle: jobTitle,
            printerConfig: printerConfig,
            paperDimensionsMm: metadata.paperDimensionsMm,
            isTestSheet: isTestSheet,
            copies: copies,
            showsPrintPanel: showsPrintPanel,
            showsProgressPanel: showsProgressPanel
        )
    }
    func makeJobMetadata(
        printerConfig: PrinterConfiguration,
        paperDimensionsMm: SizeMm,
        isTestSheet: Bool,
        copies: Int
    ) -> DirectPrintJobMetadata {
        let evaluation = CalibrationTestSheetGenerator.evaluateCalibration(for: printerConfig)
        return DirectPrintJobMetadata(
            printerName: printerConfig.printerName,
            paperDimensionsMm: paperDimensionsMm,
            appliedShiftMm: evaluation.shiftMm,
            calibrationWarnings: evaluation.warnings,
            requiresSingleSheetTrialReminder: !isTestSheet,
            trialReminderMessage: Self.trialReminderText,
            effectiveCopies: isTestSheet ? 1 : max(1, copies)
        )
    }

    func inspectFirstPageDimensionsMm(at pdfURL: URL) throws -> SizeMm {
        guard FileManager.default.fileExists(atPath: pdfURL.path),
              let doc = PDFDocument(url: pdfURL) else {
            throw DirectPrintError.unreadablePdf(pdfURL)
        }
        guard !doc.isLocked else {
            throw DirectPrintError.passwordProtectedPdf(pdfURL)
        }
        guard doc.pageCount > 0, let firstPage = doc.page(at: 0) else {
            throw DirectPrintError.emptyPdf(pdfURL)
        }
        let bounds = firstPage.bounds(for: .mediaBox)
        let widthMm = UnitConverter.ptToMm(Double(bounds.width))
        let heightMm = UnitConverter.ptToMm(Double(bounds.height))
        guard widthMm.isFinite, heightMm.isFinite, widthMm > 0.0, heightMm > 0.0 else {
            throw DirectPrintError.invalidPaperDimensions
        }
        return SizeMm(width: widthMm, height: heightMm)
    }

    func writeCalibratedSpoolPdf(
        sourcePdfURL: URL,
        destinationURL: URL,
        shiftMm: CalibrationShiftMm
    ) throws {
        guard let sourceDoc = PDFDocument(url: sourcePdfURL), !sourceDoc.isLocked, sourceDoc.pageCount > 0 else {
            throw DirectPrintError.unreadablePdf(sourcePdfURL)
        }
        try FileManager.default.createDirectory(
            at: destinationURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        var initialMediaBox = sourceDoc.page(at: 0)?.bounds(for: .mediaBox)
            ?? CGRect(x: 0.0, y: 0.0, width: UnitConverter.mmToPt(210.0), height: UnitConverter.mmToPt(297.0))
        guard let pdfContext = CGContext(destinationURL as CFURL, mediaBox: &initialMediaBox, nil) else {
            throw DirectPrintError.calibrationPdfWriteFailed(destinationURL)
        }

        let shiftXPt = CGFloat(UnitConverter.mmToPt(shiftMm.dxMm))
        let shiftYPt = CGFloat(UnitConverter.mmToPt(shiftMm.dyMm))
        for pageIndex in 0..<sourceDoc.pageCount {
            autoreleasepool {
                guard let page = sourceDoc.page(at: pageIndex) else { return }
                var mediaBox = page.bounds(for: .mediaBox)
                let boxData = Data(bytes: &mediaBox, count: MemoryLayout<CGRect>.size) as CFData
                pdfContext.beginPDFPage([kCGPDFContextMediaBox: boxData] as CFDictionary)
                pdfContext.saveGState()
                if shiftXPt != 0.0 || shiftYPt != 0.0 {
                    pdfContext.translateBy(x: shiftXPt, y: shiftYPt)
                }
                page.draw(with: .mediaBox, to: pdfContext)
                pdfContext.restoreGState()
                pdfContext.endPDFPage()
            }
        }
        pdfContext.closePDF()
    }

    @MainActor
    func runMainActorPrintOperation(
        spoolURL: URL,
        jobTitle: String,
        printerConfig: PrinterConfiguration,
        paperDimensionsMm: SizeMm,
        isTestSheet: Bool,
        copies: Int,
        showsPrintPanel: Bool,
        showsProgressPanel: Bool
    ) throws {
        guard let doc = PDFDocument(url: spoolURL) else {
            throw DirectPrintError.unreadablePdf(spoolURL)
        }
        let validated = makeValidatedPrintInfo(
            printerConfig: printerConfig,
            paperDimensionsMm: paperDimensionsMm,
            isTestSheet: isTestSheet,
            copies: copies
        )
        guard let operation = doc.printOperation(
            for: validated.printInfo,
            scalingMode: .pageScaleNone,
            autoRotate: false
        ) else {
            throw DirectPrintError.printOperationCreationFailed
        }
        operation.showsPrintPanel = showsPrintPanel
        operation.showsProgressPanel = showsProgressPanel
        operation.jobTitle = jobTitle
        guard operation.run() else {
            throw DirectPrintError.printOperationFailed(printerName: printerConfig.printerName)
        }
    }
}
