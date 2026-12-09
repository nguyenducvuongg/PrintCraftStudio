import Foundation
import os
import PDFKit
@testable import PrintCraft2DEngine
@testable import PrintCraftCore
import Testing

@Suite(.serialized)
struct StreamingPdfBenchmarkTests {
    @Test func export1000Photos6x9StaysUnderMemoryAndTimeBudget() async throws {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmp) }

        let sharedPhoto = try autoreleasepool {
            try TestImageFixture.writeJpeg(at: tmp.appendingPathComponent("sample_4k.jpg"), width: 3000, height: 4500)
        }
        let items = (0..<1000).map { OrderPhotoItem.fixture(id: "i_\($0)", photoWidthMm: 60, photoHeightMm: 90) }
        let urls = Dictionary(uniqueKeysWithValues: items.map { ($0.id, sharedPhoto) })
        let itemsById = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
        let layout = try GridSolver().solve(items: items, config: .a4Standard(margin: 5, gap: 3, bleed: 1.5))

        let rssBefore = ProcessMemoryProbe.residentBytes()
        let peakDeltaBytesLock = OSAllocatedUnfairLock(initialState: UInt64(0))
        let progressCountLock = OSAllocatedUnfairLock(initialState: 0)
        let outPdf = tmp.appendingPathComponent("batch_1000.pdf")

        let elapsed = try await ContinuousClock().measure {
            _ = try await StreamingPdfExporter().exportLayoutToPdf(
                layout: layout, itemsById: itemsById, resolvedSourceURLs: urls,
                printerConfig: nil, applyPrinterCalibration: false,
                outputPdfURL: outPdf, targetDpi: 300,
                onProgress: { _ in
                    let delta = ProcessMemoryProbe.peakSince(baseline: rssBefore)
                    peakDeltaBytesLock.withLock { if delta > $0 { $0 = delta } }
                    progressCountLock.withLock { $0 += 1 }
                }
            )
        }

        let finalDelta = ProcessMemoryProbe.peakSince(baseline: rssBefore)
        let maxPeakBytes = peakDeltaBytesLock.withLock { max($0, finalDelta) }
        let rssPeakDeltaMb = Double(maxPeakBytes) / 1_048_576.0
        let elapsedSeconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
        print(
            "StreamingPdfBenchmark: 1000 photos -> 112 A4 PDF in "
                + "\(String(format: "%.2f", elapsedSeconds))s, "
                + "peak RSS delta \(String(format: "%.2f", rssPeakDeltaMb)) MB"
        )

        #expect(elapsed <= .seconds(120))
        #expect(rssPeakDeltaMb < 600.0)
        #expect(progressCountLock.withLock { $0 } == 112)
        let doc = try #require(PDFDocument(url: outPdf))
        #expect(doc.pageCount == 112)
        let page0Box = try #require(doc.page(at: 0)?.bounds(for: .mediaBox))
        #expect(abs((page0Box.width / UnitConverter.pointsPerMm) - 210.0) <= 0.1)
        #expect(abs((page0Box.height / UnitConverter.pointsPerMm) - 297.0) <= 0.1)
    }
}
