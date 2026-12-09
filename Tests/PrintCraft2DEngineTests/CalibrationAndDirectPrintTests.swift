import AppKit
import CoreGraphics
import Foundation
import PDFKit
@testable import PrintCraft2DEngine
@testable import PrintCraftCore
import Testing

@Suite(.serialized)
struct CalibrationAndDirectPrintTests {
    @Test func calibrationTestSheetDraws15MmInsetReferenceAcrossPaperSizes() throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmp) }

        let manager = DirectPrintManager()
        let cases: [(PaperSize, SizeMm?, SizeMm)] = [
            (.a4, nil, SizeMm(width: 210.0, height: 297.0)),
            (.a5, nil, SizeMm(width: 148.0, height: 210.0)),
            (.p10x15, nil, SizeMm(width: 100.0, height: 150.0)),
            (.custom, SizeMm(width: 130.0, height: 190.0), SizeMm(width: 130.0, height: 190.0))
        ]

        for (paper, custom, expected) in cases {
            let outURL = tmp.appendingPathComponent("cal_\(paper.rawValue).pdf")
            let returnedURL = try manager.generateMarginCalibrationTestSheet(
                paperSize: paper, customPaperMm: custom, outputPdfURL: outURL
            )
            #expect(returnedURL == outURL)
            let doc = try #require(PDFDocument(url: outURL))
            #expect(doc.pageCount == 1)
            let page = try #require(doc.page(at: 0))
            let box = page.bounds(for: .mediaBox)
            #expect(abs((box.width / UnitConverter.pointsPerMm) - expected.width) <= 0.1)
            #expect(abs((box.height / UnitConverter.pointsPerMm) - expected.height) <= 0.1)
            let text = page.string ?? ""
            #expect(text.contains("15.0 mm"))
            #expect(text.contains("TOP") && text.contains("BOTTOM") && text.contains("LEFT") && text.contains("RIGHT"))
        }
    }

    @Test func makeValidatedPrintInfoEnforces1to1ScalingAndClipPagination() {
        let manager = DirectPrintManager()
        _ = manager.listSystemPrinters()

        let config = PrinterConfiguration.fixture(
            offsetTop: 1.5, offsetBottom: -0.5, offsetLeft: 2.0, offsetRight: 0.0, outputColorSpace: .srgb
        )
        let validated = manager.makeValidatedPrintInfo(
            printerConfig: config,
            paperDimensionsMm: SizeMm(width: 130.0, height: 190.0),
            isTestSheet: false,
            copies: 3
        )
        #expect(validated.printInfo.scalingFactor == 1.0)
        #expect(validated.printInfo.horizontalPagination == .clip)
        #expect(validated.printInfo.verticalPagination == .clip)
        #expect(validated.printInfo.leftMargin == 0.0 && validated.printInfo.rightMargin == 0.0)
        #expect(validated.printInfo.topMargin == 0.0 && validated.printInfo.bottomMargin == 0.0)
        #expect(!validated.printInfo.isHorizontallyCentered && !validated.printInfo.isVerticallyCentered)
        #expect(abs((Double(validated.printInfo.paperSize.width) / UnitConverter.pointsPerMm) - 130.0) <= 0.1)
        #expect(abs((Double(validated.printInfo.paperSize.height) / UnitConverter.pointsPerMm) - 190.0) <= 0.1)
        #expect(abs(validated.metadata.appliedShiftMm.dxMm - (-1.0)) <= 0.01)
        #expect(abs(validated.metadata.appliedShiftMm.dyMm - 1.0) <= 0.01)
        #expect(validated.metadata.calibrationWarnings.contains(.anisotropicFeedDrift))
        #expect(validated.metadata.requiresSingleSheetTrialReminder == true)
        #expect(validated.metadata.effectiveCopies == 3)

        let testSheetValidated = manager.makeValidatedPrintInfo(
            printerConfig: config,
            paperDimensionsMm: SizeMm(width: 210.0, height: 297.0),
            isTestSheet: true,
            copies: 4
        )
        #expect(testSheetValidated.metadata.requiresSingleSheetTrialReminder == false)
        #expect(testSheetValidated.metadata.effectiveCopies == 1)
    }

    @Test func directPrintLayoutAppliesCalibrationHeadlesslyAndHonorsTrialReminder() async throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmp) }

        let config = PrinterConfiguration.fixture(
            offsetTop: 1.5, offsetBottom: -0.5, offsetLeft: 2.0, offsetRight: 0.0, outputColorSpace: .srgb
        )
        let sourcePdf = try TestImageFixture.writePdf(
            at: tmp.appendingPathComponent("input_print.pdf"),
            pageSizesPt: [CGSize(width: UnitConverter.mmToPt(210.0), height: UnitConverter.mmToPt(297.0))]
        )
        let spoolPdf = tmp.appendingPathComponent("headless_spool.pdf")
        let headlessManager = DirectPrintManager(executionMode: .saveToPdfURL(spoolPdf))
        try await headlessManager.printLayout(pdfURL: sourcePdf, printerConfig: config, isTestSheet: false, copies: 2)

        let spooledDoc = try #require(PDFDocument(url: spoolPdf))
        let spooledBox = try #require(spooledDoc.page(at: 0)?.bounds(for: .mediaBox))
        #expect(abs((spooledBox.width / UnitConverter.pointsPerMm) - 210.0) <= 0.1)
        #expect(abs((spooledBox.height / UnitConverter.pointsPerMm) - 297.0) <= 0.1)

        let cancellingManager = DirectPrintManager(
            executionMode: .dryRunValidation,
            trialConfirmationHandler: { !$0.requiresSingleSheetTrialReminder }
        )
        await #expect(throws: DirectPrintError.cancelledByTrialReminder) {
            try await cancellingManager.printLayout(
                pdfURL: sourcePdf, printerConfig: config, isTestSheet: false, copies: 2
            )
        }
        try await cancellingManager.printLayout(pdfURL: sourcePdf, printerConfig: config, isTestSheet: true, copies: 2)
    }
}
