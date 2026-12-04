# Contract: `PrintCraft2DEngine` — Image Processing, PDF Extraction, ColorSync & Printing

**Module**: `PrintCraft2DEngine` (`CoreImage`, `ColorSync`, `PDFKit`, `AppKit.NSPrintOperation`, `ImageIO`)

---

## 1. Public Interfaces (`Swift 6 Sendable`)

```swift
public protocol ImageProcessingPipelineProtocol: Sendable {
    func computeDpi(pixelWidth: Int, pixelHeight: Int, targetMm: SizeMm, cropZoom: Double) -> DpiCheckResult
    func renderPreviewCGImage(
        item: OrderPhotoItem,
        sourceURL: URL,
        targetPixelSize: CGSize,
        softProofIccURL: URL?
    ) throws -> CGImage
}

public protocol PdfExtractionServiceProtocol: Sendable {
    func inspectPageCount(pdfURL: URL) throws -> Int
    func renderPageThumbnail(pdfURL: URL, pageIndex: Int, maxPixelDimension: Int) throws -> CGImage
}

public protocol PdfExportServiceProtocol: Sendable {
    func exportLayoutToPdf(
        layout: LayoutResult,
        itemsById: [String: OrderPhotoItem],
        resolvedSourceURLs: [String: URL],
        printerConfig: PrinterConfiguration?,
        applyPrinterCalibration: Bool,
        outputPdfURL: URL,
        targetDpi: Int,
        onProgress: @Sendable (PdfExportProgress) -> Void
    ) async throws -> PdfExportSummary
}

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
```

---

## 2. Guarantees & Tolerances

1. **Non-Destructive Guarantee**: Không bao giờ ghi đè tệp ảnh nguồn của khách (`resolvedSourceURLs`); mọi `Crop & Pan`, `Auto Enhance`, `Brightness`, `Contrast`, `Temperature`, `Da sáng`, `Trong trẻo` chạy trên `CIContext` (Metal) khi dựng preview/xuất PDF.
2. **DPI Warning Threshold**: `calculatedDpi = min(Double(pixelWidth) / (wMm / 25.4), Double(pixelHeight) / (hMm / 25.4)) * cropZoom`. Khi `calculatedDpi < 200.0`, `isBlurryWarning = true`.
3. **PDF Vector Invitation Extraction**: Khi `sourceKind == .pdfPage` và chưa gắn bộ lọc màu phá vector, xuất PDF 300 DPI MUST vẽ trực tiếp `PDFPage.draw(with: .mediaBox, to: cgContext)` trong vùng clip/transform của ô in để giữ sắc nét chữ/vector; khi có filter màu, rasterize ở đúng `300 DPI`.
4. **Streaming Memory Bound (1,000 Photos)**:
   - Giải mã từng ảnh qua `CGImageSourceCreateThumbnailAtIndex` ở đúng `kCGImageSourceThumbnailMaxPixelSize = ceil(max(bleedW_pt, bleedH_pt) * (targetDpi / 72.0))` bên trong `autoreleasepool`.
   - Đỉnh bộ nhớ khi xuất 1.000 ảnh 6×9 cm → 112 tờ A4 MUST `< 600 MB` và tổng thời gian chạy thực tế trên MacBook Pro M4 Pro `<= 120 giây`.
5. **1:1 Millimeter Print Accuracy & Margin Calibration (Rigid Centering)**:
   - Mọi bản vẽ trên PDF sử dụng `MediaBox` khớp chính xác `paperWidthMm * 72 / 25.4` × `paperHeightMm * 72 / 25.4` points (sai số `<= 0.1 mm`).
   - `CalibrationTestSheetGenerator` vẽ khung chuẩn cách đều **15.0 mm** từ 4 mép giấy kèm vạch thước mm; `PrinterConfiguration.offset{Top,Bottom,Left,Right}Mm` lưu sai lệch đo được (`measuredEdgeMm - 15.0`).
   - Phép bù trừ sử dụng **tịnh tiến cứng cân tâm không co giãn tỷ lệ** (hệ tọa độ PDF `+X` phải, `+Y` lên):
     - `shiftXMm = (offsetRightMm - offsetLeftMm) / 2.0`
     - `shiftYMm = (offsetTopMm - offsetBottomMm) / 2.0`
   - Nếu `abs(offsetLeftMm + offsetRightMm) > 1.0` hoặc `abs(offsetTopMm + offsetBottomMm) > 1.0`, trả cảnh báo `CalibrationWarning.anisotropicFeedDrift` (không scale để giữ nguyên độ chính xác 1:1 `<= 0.1 mm`).
   - Khi gọi `NSPrintOperation` (`direct_print`), luôn áp dụng bù lề; khi xuất PDF (`export_pdf`), mặc định `applyPrinterCalibration = false` (trừ khi bật xuất PDF bù lề riêng cho máy in đích) và vô hiệu hóa hoàn toàn auto-shrink (`scalingFactor = 1.0`, `horizontalPagination = .clip`, `verticalPagination = .clip`).
   - Vùng tràn lề mỗi ô ảnh bị cắt sạch trong `effectiveBleedMm = min(bleedMarginMm, gapBetweenPhotosMm / 2.0)` ở các cạnh kề nhau.
6. **ColorSync ICC Soft Proofing & Output Color Space (`sRGB` / `CMYK`)**:
   - Nếu `softProofIccURL != nil`, dựng `CGColorSpace(iccData:)` hợp lệ và áp dụng `CGColorConversionInfo` với rendering intent `.perceptual` + black-point compensation cho bản xem trước.
   - Khi xuất PDF: nếu `printerConfig?.outputColorSpace == .cmyk` và có hồ sơ CMYK hợp lệ, chuyển đổi hình ảnh sang không gian màu CMYK qua `ColorSync` trước khi ghi vào `CGPDFContext` kèm PDF OutputIntent; nếu `.srgb` (mặc định cho driver Epson/Canon/DNP), giữ `sRGB` để tránh nhân đôi chuyển đổi màu từ driver.
7. **Đường Cắt Tay Tối Ưu & Nhãn Lề Ngoài Khung Ảnh**:
   - Với `cutLineContrastMode == .highContrastDualTone`, `StreamingPdfExporter` vẽ lớp lót trắng `0.6 pt` bên dưới nét cắt tối `cutLineThicknessPt` (`0.25...1.0 pt`) để bảo đảm thấy rõ dấu cắt trên cả viền trắng lẫn ảnh tràn lề tối màu.
   - Mọi `CutMarkSegmentMm` và nhãn thông số cắt (`showMarginCutLabels`: số tờ `X/Y`, khổ giấy mm, cỡ ảnh, tổng nhát cắt `straightCutLineCount`, mã đơn `batch`) MUST cắt vùng (clip) nằm hoàn toàn ngoài mọi `frameMm` / `bleedFrameMm` khi in/xuất PDF; đánh số thứ tự cắt chỉ hiển thị tùy chọn trên UI xem trước trừ khi người dùng bật in hướng dẫn cắt ngoài lề.
