import CoreGraphics
import Foundation
import ImageIO
import PDFKit
@testable import PrintCraft2DEngine
@testable import PrintCraftCore
import Testing

@Test func all50SeasonalFrameResourcesExistInBundle() throws {
    let expectedIds = try loadSeededSeasonalTemplateIDs()
    #expect(expectedIds.count == 50)
    #expect(SeasonalFrameBundle.allFrameIDs.count == 50)
    #expect(Set(SeasonalFrameBundle.allFrameIDs) == Set(expectedIds))

    let flagshipChristmasIds = [
        "tpl_xmas_snow_ice",
        "tpl_xmas_pine_beige",
        "tpl_xmas_cream_gold_dots",
        "tpl_xmas_red_plaid",
        "tpl_xmas_gold_star",
        "tpl_xmas_candy_cane",
        "tpl_xmas_kraft_gift",
        "tpl_xmas_pine_stripes"
    ]
    for frameId in flagshipChristmasIds {
        #expect(SeasonalFrameBundle.allFrameIDs.contains(frameId))
        #expect(SeasonalFrameBundle.overlayURL(forFrameId: frameId) != nil)
        #expect(SeasonalFrameBundle.metadata(forFrameId: frameId) != nil)
    }
    #expect(SeasonalFrameBundle.overlayURL(forFrameId: "tpl_nonexistent_frame") == nil)

    try verifyAllFrameAssetsAndTotalSize(frameIds: SeasonalFrameBundle.allFrameIDs)
}

private func verifyAllFrameAssetsAndTotalSize(frameIds: [String]) throws {
    var totalBytes: Int64 = 0
    for frameId in frameIds {
        let url = try #require(SeasonalFrameBundle.overlayURL(forFrameId: frameId))
        #expect(FileManager.default.fileExists(atPath: url.path))
        let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
        let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
        #expect(size > 0)
        totalBytes += size

        let source = CGImageSourceCreateWithURL(url as CFURL, nil)
        let cgImage = source.flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
        let image = try #require(cgImage)
        #expect(image.width > 0 && image.height > 0)
        #expect(SeasonalFrameBundle.metadata(forFrameId: frameId) != nil)
    }

    let maxBundleBytes: Int64 = 5 * 1_024 * 1_024
    #expect(totalBytes > 0 && totalBytes < maxBundleBytes)
}

@Test func seasonalFrameOverlayRendersCleanlyIn300DpiPdf() async throws {
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("frame_pdf_\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmp) }

    let photoURL = try TestImageFixture.writePng(
        at: tmp.appendingPathComponent("solid_red.png"), width: 600, height: 900, solidRgb: (230, 30, 30)
    )
    let item = OrderPhotoItem.fixture(
        id: "seasonal_slot", photoWidthMm: 60.0, photoHeightMm: 90.0,
        quantity: 1, borderStyle: .none, frameStyleId: "tpl_xmas_snow_ice"
    )
    let config = LayoutSheetConfiguration.a4Standard(margin: 5.0, gap: 3.0, bleed: 0.0)
    let layout = try GridSolver().solve(items: [item], config: config)
    let outPdf = tmp.appendingPathComponent("seasonal_out.pdf")

    let summary = try await StreamingPdfExporter().exportLayoutToPdf(
        layout: layout, itemsById: [item.id: item], resolvedSourceURLs: [item.id: photoURL],
        printerConfig: nil, applyPrinterCalibration: false,
        outputPdfURL: outPdf, targetDpi: 300, onProgress: { _ in }
    )
    #expect(summary.pageCount == 1 && summary.renderedSlotCount == 1)
    let rendered = try rasterizeFirstPdfPage(url: outPdf)
    let slot = layout.sheets[0].slots[0]
    let centerPx = try TestImageFixture.pixelRGBA(
        in: rendered, x: Int((slot.frameMm.midX * 10.0).rounded()), y: Int((slot.frameMm.midY * 10.0).rounded())
    )
    let borderPx = try TestImageFixture.pixelRGBA(
        in: rendered,
        x: Int(((slot.frameMm.minX + 1.0) * 10.0).rounded()),
        y: Int(((slot.frameMm.minY + 1.0) * 10.0).rounded())
    )
    #expect(centerPx.r > 200 && centerPx.b < 60)
    #expect(borderPx.b > 220)
}

private func rasterizeFirstPdfPage(url: URL) throws -> CGImage {
    let doc = try #require(PDFDocument(url: url))
    let page = try #require(doc.page(at: 0))
    let bounds = page.bounds(for: .mediaBox)
    #expect(bounds.width > 500.0)
    let scale = 254.0 / 72.0
    let pxW = Int((Double(bounds.width) * scale).rounded())
    let pxH = Int((Double(bounds.height) * scale).rounded())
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

private func loadSeededSeasonalTemplateIDs() throws -> [String] {
    let packageRoot = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
    let seedURL = packageRoot.appendingPathComponent("Sources/PrintCraftShop/Database/SeedDataProvider.swift")
    let source = try String(contentsOf: seedURL, encoding: .utf8)
    let regex = try NSRegularExpression(pattern: #"SeasonalDescriptor\("([^"]+)""#)
    let range = NSRange(source.startIndex..<source.endIndex, in: source)
    return regex.matches(in: source, range: range).compactMap { match in
        guard let idRange = Range(match.range(at: 1), in: source) else { return nil }
        return String(source[idRange])
    }
}
