import AppKit
import CoreGraphics
import Foundation
import PDFKit
@testable import PrintCraft2DEngine
@testable import PrintCraftCore
import Testing

@Suite(.serialized)
struct PdfAccuracyAndCalibrationTests {
    @Test func exportedPdfMediaBoxMatchesA4AndCustomPaperWithinPointOneMmAndAppliesRigidShift() async throws {
        let layout = try SpecializedTemplateSolver.solveID3x4(
            items: [OrderPhotoItem.fixture(id: "id1", photoWidthMm: 30, photoHeightMm: 40, quantity: 49)],
            paperSize: .a4, borderlessMax49: true
        )
        let outURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("test_id_a4_\(UUID().uuidString).pdf")
        defer { try? FileManager.default.removeItem(at: outURL) }

        let summary = try await StreamingPdfExporter().exportLayoutToPdf(
            layout: layout, itemsById: [:], resolvedSourceURLs: [:],
            printerConfig: .fixture(offsetLeft: 2.0, offsetRight: 0.0, outputColorSpace: .srgb),
            applyPrinterCalibration: true, outputPdfURL: outURL, targetDpi: 300, onProgress: { _ in }
        )
        let doc = try #require(PDFDocument(url: outURL))
        let box = try #require(doc.page(at: 0)?.bounds(for: .mediaBox))
        #expect(abs((box.width / UnitConverter.pointsPerMm) - 210.0) <= 0.1)
        #expect(abs((box.height / UnitConverter.pointsPerMm) - 297.0) <= 0.1)
        #expect(abs(summary.appliedShiftMm.dxMm - (-1.0)) <= 0.01)
        #expect(summary.calibrationWarnings.contains(.anisotropicFeedDrift))
        #expect(!summary.warnings.contains { $0.code == .missingSourceURL })

        let customCfg = LayoutSheetConfiguration(
            paperSize: .custom, customPaperDimensionsMm: SizeMm(width: 130.0, height: 190.0),
            layoutMode: .grid, marginMm: EdgeInsetsMm(all: 6.0), gapBetweenPhotosMm: 2.0,
            bleedMarginMm: 0.0, hasCutLines: true, cutLineStyle: .fullThroughLines,
            cutLineThicknessPt: 0.35, cutLineContrastMode: .highContrastDualTone,
            manualCutOptimization: true, showMarginCutLabels: true,
            allowRotation: false, suggestEmptySlotGifts: false
        )
        let customLayout = try GridSolver().solve(
            items: [OrderPhotoItem.fixture(id: "c1", photoWidthMm: 50, photoHeightMm: 70, quantity: 2)],
            config: customCfg
        )
        let customOut = FileManager.default.temporaryDirectory
            .appendingPathComponent("test_custom_130x190_\(UUID().uuidString).pdf")
        defer { try? FileManager.default.removeItem(at: customOut) }
        let customSummary = try await StreamingPdfExporter().exportLayoutToPdf(
            layout: customLayout, itemsById: [:], resolvedSourceURLs: [:],
            printerConfig: nil, applyPrinterCalibration: false,
            outputPdfURL: customOut, targetDpi: 300, onProgress: { _ in }
        )
        let customBox = try #require(PDFDocument(url: customOut)?.page(at: 0)?.bounds(for: .mediaBox))
        #expect(abs((customBox.width / UnitConverter.pointsPerMm) - 130.0) <= 0.1)
        #expect(abs((customBox.height / UnitConverter.pointsPerMm) - 190.0) <= 0.1)
        #expect(customSummary.marginLabelsOverlapAnyPhotoSlot == false)
    }

    @Test func cmykOutputEmbedsCmykImagesAndOutputIntentAndMissingSourceEmitsAdvisoryWarning() async throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmp) }

        let iccURL = try TestImageFixture.writeGenericCMYKProfile(at: tmp.appendingPathComponent("printer.icc"))
        let photoURL = try TestImageFixture.writePng(
            at: tmp.appendingPathComponent("blue_card.png"), width: 600, height: 900, solidRgb: (20, 90, 220)
        )
        let presentItem = OrderPhotoItem.fixture(id: "present", photoWidthMm: 40, photoHeightMm: 60, quantity: 1)
        let missingItem = OrderPhotoItem.fixture(id: "missing_url", photoWidthMm: 40, photoHeightMm: 60, quantity: 1)
        let cfg = LayoutSheetConfiguration(
            paperSize: .a5, layoutMode: .grid, marginMm: EdgeInsetsMm(all: 8.0),
            gapBetweenPhotosMm: 4.0, bleedMarginMm: 1.5, hasCutLines: true, cutLineStyle: .marginTicks
        )
        let layout = try GridSolver().solve(items: [presentItem, missingItem], config: cfg)

        let outPdf = tmp.appendingPathComponent("cmyk_export.pdf")
        let options = PdfRenderOptions(config: cfg, iccProfilesDirectory: tmp)
        let printer = PrinterConfiguration.fixture(
            iccProfileRelPath: iccURL.lastPathComponent, outputColorSpace: .cmyk
        )
        let summary = try await StreamingPdfExporter(renderOptions: options).exportLayoutToPdf(
            layout: layout,
            itemsById: [presentItem.id: presentItem, missingItem.id: missingItem],
            resolvedSourceURLs: [presentItem.id: photoURL],
            printerConfig: printer, applyPrinterCalibration: false,
            outputPdfURL: outPdf, targetDpi: 300, onProgress: { _ in }
        )

        #expect(summary.outputColorSpace == .cmyk)
        #expect(summary.warnings.contains { $0.code == .missingSourceURL && $0.itemId == missingItem.id })
        #expect(!summary.warnings.contains { $0.code == .missingSourceURL && $0.itemId == presentItem.id })

        let doc = try #require(PDFDocument(url: outPdf))
        let cgDoc = try #require(doc.documentRef)
        let catalog = try #require(cgDoc.catalog)
        var outputIntents: CGPDFArrayRef?
        #expect(CGPDFDictionaryGetArray(catalog, "OutputIntents", &outputIntents))
        #expect(CGPDFArrayGetCount(try #require(outputIntents)) >= 1)
        #expect(pageContainsCMYKImageXObject(try #require(cgDoc.page(at: 1))))
    }

    @Test func rigidShiftTranslatesWithoutScalingAndPolaroidInsetStaysExact() async throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmp) }

        let redURL = try TestImageFixture.writePng(
            at: tmp.appendingPathComponent("red.png"), width: 480, height: 720, solidRgb: (230, 20, 20)
        )
        let item = OrderPhotoItem.fixture(
            id: "pol1", photoWidthMm: 54.0, photoHeightMm: 86.0, quantity: 2,
            borderStyle: .thickBase, cornerRadiusMm: 2.0, isPolaroidMini: true
        )
        let layout = try SpecializedTemplateSolver.solvePolaroidMini(
            items: [item], borderStyle: .thickBase, paperSize: .a4
        )
        let symmetricPrinter = PrinterConfiguration.fixture(
            offsetTop: 2.0, offsetBottom: -2.0, offsetLeft: 2.0, offsetRight: -2.0, outputColorSpace: .srgb
        )
        let unshiftedURL = tmp.appendingPathComponent("unshifted.pdf")
        let shiftedURL = tmp.appendingPathComponent("shifted.pdf")

        let unshiftedSummary = try await StreamingPdfExporter().exportLayoutToPdf(
            layout: layout, itemsById: [item.id: item], resolvedSourceURLs: [item.id: redURL],
            printerConfig: symmetricPrinter, applyPrinterCalibration: false,
            outputPdfURL: unshiftedURL, targetDpi: 300, onProgress: { _ in }
        )
        let shiftedSummary = try await StreamingPdfExporter().exportLayoutToPdf(
            layout: layout, itemsById: [item.id: item], resolvedSourceURLs: [item.id: redURL],
            printerConfig: symmetricPrinter, applyPrinterCalibration: true,
            outputPdfURL: shiftedURL, targetDpi: 300, onProgress: { _ in }
        )

        #expect(unshiftedSummary.appliedShiftMm == CalibrationShiftMm(dxMm: 0.0, dyMm: 0.0))
        #expect(abs(shiftedSummary.appliedShiftMm.dxMm - (-2.0)) <= 0.01)
        #expect(abs(shiftedSummary.appliedShiftMm.dyMm - 2.0) <= 0.01)
        #expect(shiftedSummary.calibrationWarnings.isEmpty)

        try verifyPolaroidPixelsAndShift(
            slot: layout.sheets[0].slots[0],
            unshiftedImg: try renderPdfPageToImage(url: unshiftedURL, pageIndex: 0, dpi: 254.0),
            shiftedImg: try renderPdfPageToImage(url: shiftedURL, pageIndex: 0, dpi: 254.0)
        )
    }

    @Test func anisotropicPrinterDriftEmitsWarningWhileKeeping1to1Shift() async throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmp) }

        let item = OrderPhotoItem.fixture(id: "a1", photoWidthMm: 50.0, photoHeightMm: 70.0, quantity: 1)
        let layout = try GridSolver().solve(items: [item], config: .a4Standard())
        let anisotropicPrinter = PrinterConfiguration.fixture(
            offsetTop: 2.5, offsetBottom: 0.0, offsetLeft: 0.0, offsetRight: 0.0
        )
        let summary = try await StreamingPdfExporter().exportLayoutToPdf(
            layout: layout, itemsById: [:], resolvedSourceURLs: [:],
            printerConfig: anisotropicPrinter, applyPrinterCalibration: true,
            outputPdfURL: tmp.appendingPathComponent("aniso.pdf"), targetDpi: 300, onProgress: { _ in }
        )
        #expect(summary.calibrationWarnings == [.anisotropicFeedDrift])
        #expect(abs(summary.appliedShiftMm.dyMm - 1.25) <= 0.01)
    }

    @Test func vectorPdfInvitationDrawsCrispVectorContentAndEditedPdfRasterizesAt300Dpi() async throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmp) }

        let inviteURL = try TestImageFixture.writePdf(
            at: tmp.appendingPathComponent("invitation.pdf"),
            pageSizesPt: [CGSize(width: 283.46, height: 425.20)]
        )
        let vectorItem = OrderPhotoItem(
            id: "invite_vec", orderId: "ord_invite_01", sourcePathDisplay: "invitation.pdf",
            sourceKind: .pdfPage, pdfPageIndex: 0, pixelWidth: 1181, pixelHeight: 1772,
            photoWidthMm: 80.0, photoHeightMm: 120.0, quantity: 1
        )
        let editedItem = OrderPhotoItem(
            id: "invite_edit", orderId: "ord_invite_01", sourcePathDisplay: "invitation.pdf",
            sourceKind: .pdfPage, pdfPageIndex: 0, pixelWidth: 1181, pixelHeight: 1772,
            photoWidthMm: 80.0, photoHeightMm: 120.0, quantity: 1,
            brightness: 20.0, colorPreset: .brightSkin
        )

        let cfg = LayoutSheetConfiguration(
            paperSize: .a4, layoutMode: .grid, marginMm: EdgeInsetsMm(all: 10.0),
            gapBetweenPhotosMm: 6.0, bleedMarginMm: 0.0, hasCutLines: true, cutLineStyle: .fullThroughLines
        )
        let layout = try GridSolver().solve(items: [vectorItem, editedItem], config: cfg)
        let outPdf = tmp.appendingPathComponent("invites_out.pdf")
        let summary = try await StreamingPdfExporter().exportLayoutToPdf(
            layout: layout,
            itemsById: [vectorItem.id: vectorItem, editedItem.id: editedItem],
            resolvedSourceURLs: [vectorItem.id: inviteURL, editedItem.id: inviteURL],
            printerConfig: nil, applyPrinterCalibration: false,
            outputPdfURL: outPdf, targetDpi: 300, onProgress: { _ in }
        )
        #expect(summary.pageCount == 1 && summary.renderedSlotCount == 2)

        let cgDoc = try #require(PDFDocument(url: outPdf)?.documentRef)
        #expect(countImageXObjects(on: try #require(cgDoc.page(at: 1))) == 1)

        let rendered = try renderPdfPageToImage(url: outPdf, pageIndex: 0, dpi: 254.0)
        let vecSlot = layout.sheets[0].slots[0]
        let topHalfPx = try TestImageFixture.pixelRGBA(
            in: rendered, x: Int((vecSlot.frameMm.midX * 10.0).rounded()),
            y: Int(((vecSlot.frameMm.minY + 30.0) * 10.0).rounded())
        )
        let bottomHalfPx = try TestImageFixture.pixelRGBA(
            in: rendered, x: Int((vecSlot.frameMm.midX * 10.0).rounded()),
            y: Int(((vecSlot.frameMm.maxY - 30.0) * 10.0).rounded())
        )
        #expect(topHalfPx.r > 200 && topHalfPx.b < 60 && bottomHalfPx.b > 200 && bottomHalfPx.r < 60)
    }

    @Test func narrowMarginsOmitLabelsWithoutSlotOverlapAndCutMarksNeverEnterPhotoInteriors() async throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmp) }

        let darkURL = try TestImageFixture.writePng(
            at: tmp.appendingPathComponent("dark.png"), width: 400, height: 600, solidRgb: (10, 10, 10)
        )
        let item = OrderPhotoItem.fixture(id: "d1", photoWidthMm: 46.0, photoHeightMm: 71.0, quantity: 4)
        let narrowCfg = LayoutSheetConfiguration(
            paperSize: .p10x15, layoutMode: .grid, marginMm: EdgeInsetsMm(all: 2.0),
            gapBetweenPhotosMm: 4.0, bleedMarginMm: 2.0, hasCutLines: true,
            cutLineStyle: .fullThroughLines, cutLineThicknessPt: 0.5,
            cutLineContrastMode: .highContrastDualTone, showMarginCutLabels: true
        )
        let layout = try GridSolver().solve(items: [item], config: narrowCfg)
        let outPdf = tmp.appendingPathComponent("narrow_cutmarks.pdf")
        let options = PdfRenderOptions(config: narrowCfg)
        let summary = try await StreamingPdfExporter(renderOptions: options).exportLayoutToPdf(
            layout: layout, itemsById: [item.id: item], resolvedSourceURLs: [item.id: darkURL],
            printerConfig: nil, applyPrinterCalibration: false,
            outputPdfURL: outPdf, targetDpi: 300, onProgress: { _ in }
        )
        #expect(summary.marginLabelsOverlapAnyPhotoSlot == false)
        #expect(summary.warnings.contains { $0.code == .marginTooNarrowForCutLabels })

        let rendered = try renderPdfPageToImage(url: outPdf, pageIndex: 0, dpi: 254.0)
        for slot in layout.sheets[0].slots {
            let centerPx = try TestImageFixture.pixelRGBA(
                in: rendered, x: Int((slot.frameMm.midX * 10.0).rounded()),
                y: Int((slot.frameMm.midY * 10.0).rounded())
            )
            #expect(centerPx.r < 30 && centerPx.g < 30 && centerPx.b < 30)
        }

        let slot0 = layout.sheets[0].slots[0]
        let highRes = try renderPdfPageToImage(url: outPdf, pageIndex: 0, dpi: 720.0)
        let lineX = Int(((slot0.frameMm.maxX * UnitConverter.pointsPerMm) * 10.0).rounded())
        let sampleY = Int(((1.0 * UnitConverter.pointsPerMm) * 10.0).rounded())
        let centerLinePx = try TestImageFixture.pixelRGBA(in: highRes, x: lineX, y: sampleY)
        let haloLeftPx = try TestImageFixture.pixelRGBA(in: highRes, x: lineX - 5, y: sampleY)
        #expect(centerLinePx.r < 70 && centerLinePx.g < 70 && centerLinePx.b < 70)
        #expect(haloLeftPx.r > 200 && haloLeftPx.g > 200 && haloLeftPx.b > 200)
    }
}

private func verifyPolaroidPixelsAndShift(
    slot: PlacedPhotoSlot,
    unshiftedImg: CGImage,
    shiftedImg: CGImage
) throws {
    let inset0 = SpecializedTemplateSolver.insetContentRect(
        for: slot.frameMm, borderStyle: slot.borderStyle, isRotated90: slot.isRotated90
    )
    let pxPerMm = 10.0
    let photoCenterPx = try TestImageFixture.pixelRGBA(
        in: unshiftedImg,
        x: Int((inset0.midX * pxPerMm).rounded()),
        y: Int((inset0.midY * pxPerMm).rounded())
    )
    #expect(photoCenterPx.r > 200 && photoCenterPx.g < 60 && photoCenterPx.b < 60)

    let baseCenterPx = try TestImageFixture.pixelRGBA(
        in: unshiftedImg,
        x: Int(((slot.frameMm.maxX - 7.0) * pxPerMm).rounded()),
        y: Int((slot.frameMm.midY * pxPerMm).rounded())
    )
    #expect(baseCenterPx.r > 240 && baseCenterPx.g > 240 && baseCenterPx.b > 240)

    let shiftedSamplePx = try TestImageFixture.pixelRGBA(
        in: shiftedImg,
        x: Int(((inset0.minX + 2.0 - 2.0) * pxPerMm).rounded()),
        y: Int(((inset0.minY + 2.0 - 2.0) * pxPerMm).rounded())
    )
    #expect(shiftedSamplePx.r > 200 && shiftedSamplePx.g < 60 && shiftedSamplePx.b < 60)
}

private func renderPdfPageToImage(url: URL, pageIndex: Int, dpi: Double) throws -> CGImage {
    let doc = try #require(PDFDocument(url: url))
    let page = try #require(doc.page(at: pageIndex))
    let bounds = page.bounds(for: .mediaBox)
    let scale = dpi / 72.0
    let pxW = max(1, Int((Double(bounds.width) * scale).rounded()))
    let pxH = max(1, Int((Double(bounds.height) * scale).rounded()))
    let srgb = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    let ctx = try #require(CGContext(
        data: nil, width: pxW, height: pxH, bitsPerComponent: 8, bytesPerRow: pxW * 4,
        space: srgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ))
    ctx.setFillColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0)
    ctx.fill(CGRect(x: 0, y: 0, width: pxW, height: pxH))
    ctx.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
    page.draw(with: .mediaBox, to: ctx)
    return try #require(ctx.makeImage())
}

private func countImageXObjects(on page: CGPDFPage) -> Int {
    guard let pageDict = page.dictionary else { return 0 }
    var resources: CGPDFDictionaryRef?
    guard CGPDFDictionaryGetDictionary(pageDict, "Resources", &resources), let resources else { return 0 }
    var xObjects: CGPDFDictionaryRef?
    guard CGPDFDictionaryGetDictionary(resources, "XObject", &xObjects), let xObjects else { return 0 }
    var count = 0
    CGPDFDictionaryApplyFunction(xObjects, { _, object, info in
        guard let info else { return }
        var stream: CGPDFStreamRef?
        if CGPDFObjectGetValue(object, .stream, &stream),
           let stream, let streamDict = CGPDFStreamGetDictionary(stream) {
            var subtype: UnsafePointer<Int8>?
            if CGPDFDictionaryGetName(streamDict, "Subtype", &subtype),
               let subtype, String(cString: subtype) == "Image" {
                info.assumingMemoryBound(to: Int.self).pointee += 1
            }
        }
    }, &count)
    return count
}

private func pageContainsCMYKImageXObject(_ page: CGPDFPage) -> Bool {
    guard let pageDict = page.dictionary else { return false }
    var resources: CGPDFDictionaryRef?
    guard CGPDFDictionaryGetDictionary(pageDict, "Resources", &resources), let resources else { return false }
    var xObjects: CGPDFDictionaryRef?
    guard CGPDFDictionaryGetDictionary(resources, "XObject", &xObjects), let xObjects else { return false }
    var found = false
    CGPDFDictionaryApplyFunction(xObjects, { _, object, info in
        guard let info else { return }
        var stream: CGPDFStreamRef?
        guard CGPDFObjectGetValue(object, .stream, &stream),
              let stream, let streamDict = CGPDFStreamGetDictionary(stream) else { return }
        var subtype: UnsafePointer<Int8>?
        guard CGPDFDictionaryGetName(streamDict, "Subtype", &subtype),
              let subtype, String(cString: subtype) == "Image" else { return }
        var csName: UnsafePointer<Int8>?
        if CGPDFDictionaryGetName(streamDict, "ColorSpace", &csName),
           let csName, String(cString: csName) == "DeviceCMYK" {
            info.assumingMemoryBound(to: Bool.self).pointee = true
            return
        }
        var csArray: CGPDFArrayRef?
        if CGPDFDictionaryGetArray(streamDict, "ColorSpace", &csArray),
           let csArray, CGPDFArrayGetCount(csArray) >= 2 {
            var iccStream: CGPDFStreamRef?
            if CGPDFArrayGetStream(csArray, 1, &iccStream),
               let iccStream, let iccDict = CGPDFStreamGetDictionary(iccStream) {
                var components: CGPDFInteger = 0
                if CGPDFDictionaryGetInteger(iccDict, "N", &components), components == 4 {
                    info.assumingMemoryBound(to: Bool.self).pointee = true
                }
            }
        }
    }, &found)
    return found
}
