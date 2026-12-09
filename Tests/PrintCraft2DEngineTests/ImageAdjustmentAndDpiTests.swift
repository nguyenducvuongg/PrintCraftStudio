import CoreGraphics
import CryptoKit
import Foundation
import ImageIO
@testable import PrintCraft2DEngine
@testable import PrintCraftCore
import Testing

@Test func nonDestructiveFiltersAndDpiWarningPreserveOriginalFileSha256() throws {
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmp) }

    let srcURL = try TestImageFixture.writePng(
        at: tmp.appendingPathComponent("lowres.png"),
        width: 600,
        height: 800
    )
    let beforeHash = SHA256.hash(data: try Data(contentsOf: srcURL))

    let dpi = DpiAnalyzer.compute(
        pixelWidth: 600,
        pixelHeight: 800,
        targetMm: SizeMm(width: 100, height: 150),
        cropZoom: 1.0
    )
    #expect(dpi.effectiveDpi < 200.0)
    #expect(dpi.isBlurryWarning == true)

    let item = OrderPhotoItem.fixture(
        id: "i1",
        brightness: 12,
        contrast: 8,
        temperature: -10,
        colorPreset: .brightSkin
    )
    let preview = try CoreImageAdjustmentPipeline().renderPreviewCGImage(
        item: item,
        sourceURL: srcURL,
        targetPixelSize: CGSize(width: 400, height: 600),
        softProofIccURL: nil
    )
    #expect(preview.width == 400 && preview.height == 600)
    #expect(SHA256.hash(data: try Data(contentsOf: srcURL)) == beforeHash)
}

@Test func zoomedInCropDividesDpiAndTriggersBlurryWarning() {
    let target = SizeMm(width: 100.0, height: 150.0)
    let unzoomed = DpiAnalyzer.compute(pixelWidth: 1800, pixelHeight: 2700, targetMm: target, cropZoom: 1.0)
    #expect(abs(unzoomed.effectiveDpi - 457.2) < 0.5)
    #expect(unzoomed.isBlurryWarning == false)
    #expect(unzoomed.suggestions.isEmpty)

    let zoomed = CoreImageAdjustmentPipeline().computeDpi(
        pixelWidth: 1800,
        pixelHeight: 2700,
        targetMm: target,
        cropZoom: 2.5
    )
    #expect(abs(zoomed.effectiveDpi - (457.2 / 2.5)) < 0.5)
    #expect(zoomed.effectiveDpi < 200.0)
    #expect(zoomed.isBlurryWarning == true)
    #expect(zoomed.recommendedMaxPrintSizeMm.width < target.width)
    #expect(zoomed.recommendedMaxPrintSizeMm.height < target.height)
    #expect(!zoomed.suggestions.isEmpty)
}

@Test func cropPanAndAdjustmentsModifyPixelsNonDestructively() throws {
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmp) }

    let quadURL = try TestImageFixture.writePng(
        at: tmp.appendingPathComponent("quad.png"),
        width: 200,
        height: 200,
        quadrantColors: true
    )
    let quadHash = SHA256.hash(data: try Data(contentsOf: quadURL))
    let pipeline = CoreImageAdjustmentPipeline()

    let topLeftItem = OrderPhotoItem(
        id: "tl", orderId: "ord_test_0001", sourcePathDisplay: "quad.png",
        pixelWidth: 200, pixelHeight: 200, photoWidthMm: 100, photoHeightMm: 100,
        cropX: 0.0, cropY: 0.0, cropZoom: 2.0
    )
    let topLeftImg = try pipeline.renderPreviewCGImage(
        item: topLeftItem, sourceURL: quadURL, targetPixelSize: CGSize(width: 64, height: 64), softProofIccURL: nil
    )
    let tlPixel = try TestImageFixture.pixelRGBA(in: topLeftImg, x: 32, y: 32)
    #expect(tlPixel.r > 180 && tlPixel.g < 80 && tlPixel.b < 80)

    let bottomRightItem = OrderPhotoItem(
        id: "br", orderId: "ord_test_0001", sourcePathDisplay: "quad.png",
        pixelWidth: 200, pixelHeight: 200, photoWidthMm: 100, photoHeightMm: 100,
        cropX: 1.0, cropY: 1.0, cropZoom: 2.0
    )
    let bottomRightImg = try pipeline.renderPreviewCGImage(
        item: bottomRightItem, sourceURL: quadURL, targetPixelSize: CGSize(width: 64, height: 64), softProofIccURL: nil
    )
    let brPixel = try TestImageFixture.pixelRGBA(in: bottomRightImg, x: 32, y: 32)
    #expect(brPixel.r > 180 && brPixel.g > 180 && brPixel.b < 80)

    let grayURL = try TestImageFixture.writePng(
        at: tmp.appendingPathComponent("gray.png"), width: 80, height: 80, solidRgb: (120, 120, 120)
    )
    let brightItem = OrderPhotoItem.fixture(id: "bright", brightness: 45, contrast: 15, temperature: 55)
    let warmBrightImg = try pipeline.renderPreviewCGImage(
        item: brightItem, sourceURL: grayURL, targetPixelSize: CGSize(width: 40, height: 40), softProofIccURL: nil
    )
    let warmPx = try TestImageFixture.pixelRGBA(in: warmBrightImg, x: 20, y: 20)
    #expect(warmPx.r > 130 && warmPx.r > warmPx.b)

    for preset in [ColorPresetName.auto, .clear] {
        let out = try pipeline.renderPreviewCGImage(
            item: OrderPhotoItem.fixture(id: preset.rawValue, colorPreset: preset),
            sourceURL: quadURL, targetPixelSize: CGSize(width: 64, height: 64), softProofIccURL: nil
        )
        #expect(out.width == 64 && out.height == 64)
    }
    #expect(SHA256.hash(data: try Data(contentsOf: quadURL)) == quadHash)
}

@Test func exifOrientationRendersUprightInPreview() throws {
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmp) }

    // Quadrant image 200x100 with EXIF orientation 6 (90 deg CW): top-left red rotates to top-right red.
    let exifURL = try TestImageFixture.writeJpeg(
        at: tmp.appendingPathComponent("exif6.jpg"),
        width: 200,
        height: 100,
        quadrantColors: true,
        orientation: 6,
        quality: 0.95
    )
    let item = OrderPhotoItem.fixture(id: "exif", pixelWidth: 100, pixelHeight: 200)
    let upright = try CoreImageAdjustmentPipeline().renderPreviewCGImage(
        item: item, sourceURL: exifURL, targetPixelSize: CGSize(width: 100, height: 200), softProofIccURL: nil
    )
    #expect(upright.width == 100 && upright.height == 200)
    let topLeft = try TestImageFixture.pixelRGBA(in: upright, x: 25, y: 25)
    let topRight = try TestImageFixture.pixelRGBA(in: upright, x: 75, y: 25)
    let bottomLeft = try TestImageFixture.pixelRGBA(in: upright, x: 25, y: 175)
    #expect(topLeft.b > 170 && topLeft.r < 90)
    #expect(topRight.r > 170 && topRight.b < 90)
    #expect(bottomLeft.r > 170 && bottomLeft.g > 170 && bottomLeft.b < 90)
}

@Test func pdfPageExtractorNormalizesRotationAndRejectsLockedPdf() throws {
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmp) }

    let pdfURL = try TestImageFixture.writePdf(
        at: tmp.appendingPathComponent("invite.pdf"),
        pageSizesPt: [CGSize(width: 200, height: 400), CGSize(width: 200, height: 400)],
        rotations: [0, 90]
    )
    let lockedURL = try TestImageFixture.writePdf(
        at: tmp.appendingPathComponent("locked.pdf"),
        pageSizesPt: [CGSize(width: 200, height: 300)],
        password: "secret"
    )

    let extractor = PdfPageExtractor()
    #expect(try extractor.inspectPageCount(pdfURL: pdfURL) == 2)
    let page1 = try extractor.inspectPage(pdfURL: pdfURL, pageIndex: 1)
    #expect(abs(page1.physicalSizePt.width - 400.0) < 0.1 && abs(page1.physicalSizePt.height - 200.0) < 0.1)
    #expect(page1.rotationDegrees == 90)

    let thumb1 = try extractor.renderPageThumbnail(pdfURL: pdfURL, pageIndex: 1, maxPixelDimension: 200)
    #expect(thumb1.width == 200 && thumb1.height == 100)
    let leftPx = try TestImageFixture.pixelRGBA(in: thumb1, x: 20, y: 50)
    let rightPx = try TestImageFixture.pixelRGBA(in: thumb1, x: 180, y: 50)
    #expect(leftPx.b > 180 && leftPx.r < 60 && rightPx.r > 180 && rightPx.b < 60)

    let pdfItem = OrderPhotoItem(
        id: "pdf_p1", orderId: "ord_test_0001", sourcePathDisplay: "invite.pdf",
        sourceKind: .pdfPage, pdfPageIndex: 1, pixelWidth: 1667, pixelHeight: 833
    )
    let renderedPdf = try CoreImageAdjustmentPipeline().renderPreviewCGImage(
        item: pdfItem, sourceURL: pdfURL, targetPixelSize: CGSize(width: 300, height: 150), softProofIccURL: nil
    )
    #expect(renderedPdf.width == 300 && renderedPdf.height == 150)
    #expect(throws: PdfExtractionError.passwordProtected(lockedURL)) {
        _ = try extractor.inspectPageCount(pdfURL: lockedURL)
    }
    #expect(throws: PdfExtractionError.pageIndexOutOfBounds(index: 5, pageCount: 2)) {
        _ = try extractor.inspectPage(pdfURL: pdfURL, pageIndex: 5)
    }
}

@Test func orderIntakeIsolatesCorruptLockedAndMissingFiles() throws {
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmp) }

    let paths = StoragePaths(rootDirectory: tmp.appendingPathComponent("storage"))
    try paths.ensureDirectoriesExist()

    let dropDir = tmp.appendingPathComponent("customer_drop")
    let nestedDir = dropDir.appendingPathComponent("nested")
    let goodPng = try TestImageFixture.writePng(
        at: nestedDir.appendingPathComponent("good.png"), width: 900, height: 1200
    )
    let corruptJpg = try TestImageFixture.writeCorruptFile(at: nestedDir.appendingPathComponent("corrupt.jpg"))
    let corruptPdf = try TestImageFixture.writeCorruptFile(at: dropDir.appendingPathComponent("broken.pdf"))
    let notesTxt = try TestImageFixture.writeCorruptFile(at: dropDir.appendingPathComponent("notes.txt"))
    let lockedPdf = try TestImageFixture.writePdf(
        at: tmp.appendingPathComponent("locked.pdf"),
        pageSizesPt: [CGSize(width: 200, height: 200)],
        password: "pass"
    )
    let missingURL = tmp.appendingPathComponent("does_not_exist.png")

    let batch = try OrderIntakeService(storagePaths: paths).ingest(
        urls: [dropDir, lockedPdf, missingURL],
        orderId: "ord_intake_0001",
        storageMode: .bookmarkReference
    )
    #expect(batch.acceptedItems.count == 1)
    #expect(batch.acceptedItems.first?.sourcePathDisplay == goodPng.lastPathComponent)
    #expect(batch.skippedFiles.count == 5)
    #expect(batch.skippedFiles.contains { $0.error == .unreadableOrCorruptImage(corruptJpg) })
    #expect(batch.skippedFiles.contains { $0.error == .unreadableOrCorruptPDF(corruptPdf) })
    #expect(batch.skippedFiles.contains { $0.error == .unsupportedFileType(notesTxt) })
    #expect(batch.skippedFiles.contains { $0.error == .passwordProtectedPDF(lockedPdf) })
    #expect(batch.skippedFiles.contains { $0.error == .fileNotFound(missingURL) })
}

@Test func orderIntakeGeneratesCompactThumbnailsAndRespectsStorageModes() throws {
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmp) }

    let paths = StoragePaths(rootDirectory: tmp.appendingPathComponent("storage"))
    try paths.ensureDirectoriesExist()

    let portraitJpg = try TestImageFixture.writeJpeg(
        at: tmp.appendingPathComponent("portrait_exif6.jpg"), width: 1200, height: 800, orientation: 6
    )
    let multiPdf = try TestImageFixture.writePdf(
        at: tmp.appendingPathComponent("card.pdf"),
        pageSizesPt: [CGSize(width: 288, height: 432), CGSize(width: 288, height: 432)]
    )

    let service = OrderIntakeService(storagePaths: paths)
    let refBatch = try service.ingest(urls: [portraitJpg, multiPdf], orderId: "ord_intake_0002")
    #expect(refBatch.acceptedItems.count == 3 && refBatch.skippedFiles.isEmpty)

    let portrait = try #require(refBatch.acceptedItems.first { $0.sourceKind == .image })
    #expect(portrait.pixelWidth == 800 && portrait.pixelHeight == 1200 && portrait.archivedRelPath == nil)
    let resolved = try SecurityScopedBookmarkService.resolveBookmark(try #require(portrait.bookmarkData))
    #expect(resolved.url.standardizedFileURL == portraitJpg.standardizedFileURL)
    #expect(refBatch.acceptedItems.filter { $0.sourceKind == .pdfPage }.map(\.pdfPageIndex) == [0, 1])

    for item in refBatch.acceptedItems {
        let thumbURL = try #require(refBatch.thumbnailURLsByItemId[item.id])
        #expect(thumbURL.path.hasPrefix(paths.thumbnailsCacheDir.path))
        let bytes = try #require(try FileManager.default.attributesOfItem(atPath: thumbURL.path)[.size] as? Int)
        #expect(bytes > 0 && bytes <= 65_536)
    }
    #expect(try FileManager.default.contentsOfDirectory(at: paths.orders2DDir, includingPropertiesForKeys: nil).isEmpty)

    let archivedBatch = try service.ingest(
        urls: [portraitJpg], orderId: "ord_intake_0003", storageMode: .archivedCopy
    )
    let relPath = try #require(archivedBatch.acceptedItems.first?.archivedRelPath)
    #expect(FileManager.default.fileExists(atPath: paths.orders2DDir.appendingPathComponent(relPath).path))
}

@Test func colorSyncSoftProofingValidatesIccShiftsOutOfGamutAndConvertsCmyk() throws {
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmp) }

    let iccURL = try TestImageFixture.writeGenericCMYKProfile(at: tmp.appendingPathComponent("printer.icc"))
    let badIccURL = try TestImageFixture.writeCorruptFile(at: tmp.appendingPathComponent("corrupt.icc"))
    let wrongExtURL = try TestImageFixture.writeCorruptFile(at: tmp.appendingPathComponent("notes.txt"))

    let validated = try ColorSyncSoftProofing.validateICCProfile(at: iccURL)
    #expect(validated.model == .cmyk)
    #expect(throws: ColorSyncError.invalidICCProfile(badIccURL)) {
        _ = try ColorSyncSoftProofing.validateICCProfile(at: badIccURL)
    }
    #expect(throws: ColorSyncError.unsupportedProfileExtension(wrongExtURL)) {
        _ = try ColorSyncSoftProofing.validateICCProfile(at: wrongExtURL)
    }

    let neonGreenURL = try TestImageFixture.writePng(
        at: tmp.appendingPathComponent("neon.png"), width: 32, height: 32, solidRgb: (0, 255, 0)
    )
    let pipeline = CoreImageAdjustmentPipeline()
    let unproofed = try pipeline.renderPreviewCGImage(
        item: .fixture(id: "neon"), sourceURL: neonGreenURL, targetPixelSize: CGSize(width: 32, height: 32),
        softProofIccURL: nil
    )
    let proofed = try pipeline.renderPreviewCGImage(
        item: .fixture(id: "neon"), sourceURL: neonGreenURL, targetPixelSize: CGSize(width: 32, height: 32),
        softProofIccURL: iccURL
    )
    let rawPx = try TestImageFixture.pixelRGBA(in: unproofed, x: 16, y: 16)
    let proofPx = try TestImageFixture.pixelRGBA(in: proofed, x: 16, y: 16)
    #expect(rawPx.r < 10 && rawPx.g > 245 && rawPx.b < 10)
    #expect(abs(Int(proofPx.r) - Int(rawPx.r)) + abs(Int(proofPx.g) - Int(rawPx.g)) > 40)

    let cmykImage = try ColorSyncSoftProofing.convertForPrintOutput(
        unproofed, outputColorSpace: .cmyk, iccProfileURL: iccURL
    )
    #expect(cmykImage.colorSpace?.model == .cmyk && cmykImage.width == 32 && cmykImage.height == 32)
    let fallbackCmyk = try ColorSyncSoftProofing.convertForPrintOutput(
        unproofed, outputColorSpace: .cmyk, iccProfileURL: nil
    )
    #expect(fallbackCmyk.colorSpace?.model == .cmyk)
    let srgbImage = try ColorSyncSoftProofing.convertForPrintOutput(
        unproofed, outputColorSpace: .srgb, iccProfileURL: nil
    )
    #expect(srgbImage.colorSpace?.model == .rgb)
}

@Test func colorSyncConvertToCmykCompositesTransparentPngOnWhitePaper() throws {
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmp) }

    let iccURL = try TestImageFixture.writeGenericCMYKProfile(at: tmp.appendingPathComponent("printer.icc"))
    let transparentPngURL = try TestImageFixture.writePng(
        at: tmp.appendingPathComponent("transparent.png"),
        width: 16,
        height: 16,
        solidRgba: (0, 0, 0, 0)
    )
    let source = try #require(CGImageSourceCreateWithURL(transparentPngURL as CFURL, nil))
    let transparentCG = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))

    // Soft-proof must keep transparent alpha intact
    let softProofed = try ColorSyncSoftProofing.softProof(transparentCG, iccProfileURL: iccURL)
    let proofedPx = try TestImageFixture.pixelRGBA(in: softProofed, x: 8, y: 8)
    #expect(proofedPx.a == 0)

    // CMYK export has no alpha channel and must composite transparent regions onto white paper (not black)
    let cmykImage = try ColorSyncSoftProofing.convertToCMYK(transparentCG, cmykIccURL: iccURL)
    let cmykData = try #require(cmykImage.dataProvider?.data as Data?)
    let cmykBytes = [UInt8](cmykData)
    #expect(cmykBytes.count >= 4)
    #expect(cmykBytes[0] <= 5 && cmykBytes[1] <= 5 && cmykBytes[2] <= 5 && cmykBytes[3] <= 5)

    let renderedWhite = try TestImageFixture.pixelRGBA(in: cmykImage, x: 8, y: 8)
    #expect(renderedWhite.r > 245 && renderedWhite.g > 245 && renderedWhite.b > 245)
}
