# Contract: `PrintCraft2DEngine` — Layout & Bin Packing Engine

**Module**: `PrintCraft2DEngine` (pure Swift value types, depends only on `PrintCraftCore`)

---

## 1. Coordinate & Physical Unit Standards

- Đơn vị nội bộ: **milimet (`Double`, độ chính xác `<= 0.01 mm`)**.
- Hệ số quy đổi PDF PostScript Point chuẩn: `pointsPerMm = 72.0 / 25.4` (`2.834645669291339`).
- Kích thước khổ giấy chuẩn:
  - `A4`: `210.0 × 297.0 mm`
  - `A5`: `148.0 × 210.0 mm`
  - `10x15`: `100.0 × 150.0 mm` (hỗ trợ cả `102 × 152 mm` khi cấu hình custom xưởng)
  - `custom`: `customPaperWidthMm × customPaperHeightMm`

---

## 2. Public Interfaces (`Swift 6 Sendable`)

```swift
public enum CutLineStyle: String, Sendable, Codable, CaseIterable {
    case marginTicks         // Vạch ngoài lề (cắt mép vẫn giữ dấu căn thước ở cạnh còn lại)
    case fullThroughLines    // Đường cắt thẳng xuyên suốt 2 mép tờ (tự ngắt khỏi ruột ảnh)
    case sharedCutLines      // Đường cắt chung duy nhất tại ranh giới gap == 0 mm (vd. 3x4 49/A4)
    case cornerTicks         // Dấu chữ thập 4 góc từng ô ảnh
}

public enum CutLineContrastMode: String, Sendable, Codable, CaseIterable {
    case darkGray               // Nét xám đậm đơn sắc trên nền sáng
    case highContrastDualTone   // Quầng trắng 0.6 pt + nét tối (nhìn rõ cả trên nền ảnh tối)
}

public enum CutMarkSegmentKind: String, Sendable, Codable, Equatable {
    case marginTick
    case fullThrough
    case sharedSeam
    case cornerTick
}

public struct CutMarkSegmentMm: Sendable, Codable, Equatable {
    public let startMm: PointMm
    public let endMm: PointMm
    public let kind: CutMarkSegmentKind
    public let cutOrderHint: Int?        // Thứ tự cắt gợi ý cho cắt tay (không in đè ruột ảnh)
}

public struct LayoutSheetConfiguration: Sendable, Codable, Equatable {
    public var paperSize: PaperSize
    public var customPaperDimensionsMm: SizeMm?
    public var layoutMode: LayoutMode
    public var marginMm: EdgeInsetsMm
    public var gapBetweenPhotosMm: Double
    public var bleedMarginMm: Double
    public var hasCutLines: Bool
    public var cutLineStyle: CutLineStyle
    public var cutLineThicknessPt: Double
    public var cutLineContrastMode: CutLineContrastMode
    public var manualCutOptimization: Bool
    public var showMarginCutLabels: Bool
    public var allowRotation: Bool
    public var suggestEmptySlotGifts: Bool
}

public struct PlacedPhotoSlot: Sendable, Codable, Equatable, Identifiable {
    public let id: String
    public let sheetIndex: Int
    public let orderItemId: String
    public let originOrderId: String?     // Non-nil when batching multiple orders
    public let frameMm: RectMm            // Trim box (exact finished size in mm)
    public let bleedFrameMm: RectMm       // Outer bleed box
    public let isRotated90: Bool
    public let borderStyle: BorderStyle
    public let cornerRadiusMm: Double
    public let frameStyleId: String?
    public let isPolaroidMini: Bool
    public let isGiftSuggestion: Bool
}

public struct LayoutSheet: Sendable, Codable, Equatable, Identifiable {
    public let id: String
    public let sheetIndex: Int
    public let paperDimensionsMm: SizeMm
    public let slots: [PlacedPhotoSlot]
    public let straightCutLineCount: Int   // Tổng số nhát cắt thẳng tối ưu trên tờ
}

public struct LayoutResult: Sendable, Codable, Equatable {
    public let sheets: [LayoutSheet]
    public let totalPlacedPhotos: Int
    public let totalSheetCount: Int
    public let paperUtilizationPercent: Double   // 0...100
    public let paperWastePercent: Double         // 100 - utilization
    public let cutMarksPerSheet: [[CutMarkSegmentMm]]
    public let emptySlotGiftCandidates: [EmptySlotSuggestion]
    public let warnings: [LayoutWarning]
}

public protocol LayoutSolverProtocol: Sendable {
    func solve(items: [OrderPhotoItem], config: LayoutSheetConfiguration) throws -> LayoutResult
}
```

---

## 3. Mode-Specific Guarantees (Required Assertions)

| Mode | Required Behavior & Benchmarks |
|---|---|
| `grid` | Xếp đều theo hàng/cột trên vùng in khả dụng với bước ô `pitch = trimSize + gapBetweenPhotosMm` (bleed không cộng vào pitch mà kẹp trong `min(bleedMarginMm, gapBetweenPhotosMm / 2.0)`). **1.000 ảnh 60×90 mm trên A4 (210×297 mm, `margin = 5 mm`, `gap = 3 mm`, `bleed = 1.5 mm`)** tiêu tốn `196 × 286 mm <= 210 × 297 mm` → **9 ảnh/tờ** (`3 × 3`) → đúng **112 tờ A4** (`111 × 9 + 1`), hoàn tất tính toán bố cục `< 250 ms`. |
| `repeat` | Nhân bản 1 ảnh nguồn theo `quantity` (hoặc lấp đầy tờ đầu tiên). |
| `single` | Căn giữa 1 ảnh vừa vặn vùng an toàn của khổ giấy. |
| `multi_size` | Thuật toán **MaxRects-BSSF + Guillotine Strip Pass** thử xoay 0°/90° khi `allowRotation == true`. Với bộ ảnh hỗn hợp tiêu chuẩn (vd. `5 × 60×90` + `3 × 130×180`, hoặc `100×150` + `60×90` + `30×40`), hiệu suất diện tích sử dụng `paperUtilizationPercent` MUST nằm trong khoảng **76.0% – 91.0%** (`waste <= 24%`). |
| `collage` | Nạp khung tọa độ định sẵn từ template collage (bao gồm dải Photobooth 4 ảnh dọc). |
| `batch` | Gom ảnh dư từ nhiều `OrderPhotoItem` thuộc nhiều `sourceOriginOrderId` vào chung sheet và gắn `originOrderId` trên mỗi `PlacedPhotoSlot`. |

---

## 4. Specialized Presets & Empty-Slot Gift Rules

1. **Ảnh thẻ 3x4 (`30.0 × 40.0 mm`, sai số trim `<= 0.1 mm`)**:
   - **Mẫu tối đa A4 (49 tấm = `7 × 7`)**: Vì `7 × 30.0 = 210.0 mm` bằng đúng bề ngang A4, cấu hình preset dùng **đường cắt chung mép ngang (`marginLeft = marginRight = 0.0 mm`, `gapX = 0.0 mm`, `effectiveBleed = 0.0 mm`)** và `marginTop = marginBottom = 5.5 mm`, `gapY = 1.0 mm` (`7 × 40 + 6 = 286 mm`), kèm cờ cảnh báo nhắc bật chế độ in tràn lề (borderless) trên driver nếu máy in không cắt mép vật lý; song song cung cấp preset **36 tấm (6×6)** có lề an toàn `5.0 mm` & khe `2.0 mm`.
   - **Trên khổ 10x15 cm (`100.0 × 150.0 mm`, `allowRotation = true`)**: Tự động xoay ngang `40.0 × 30.0 mm` (`2 cols × 40 = 80 mm` với `marginX = 8.0 mm`, `gapX = 4.0 mm`; `5 rows × 30 = 150.0 mm` dùng **đường cắt chung hàng dọc `marginTop = marginBottom = 0.0 mm`, `gapY = 0.0 mm`**) để xếp đúng **10 tấm (`2 × 5`)**.
2. **Polaroid Mini (`54.0 × 86.0 mm`) vs Polaroid 6×9 (`60.0 × 90.0 mm`)**:
   - `Polaroid Mini` có kích thước thành phẩm chuẩn **54.0 × 86.0 mm**; khi xoay ngang `86.0 × 54.0 mm` trên A4 (`210 × 297 mm`), `2 cols × 86 = 172 mm` (`marginX = 14 mm`, `gapX = 10 mm`) × `5 rows × 54 = 270 mm` (`marginY = 7.5 mm`, `gapY = 3.0 mm`) cho đúng **10 tấm (`2 × 5`)** có đầy đủ khe và lề cắt.
   - `Polaroid 6x9` (`60.0 × 90.0 mm`) xếp tối đa **9 tấm (`3 × 3`)** trên A4.
   - Mọi `borderStyle` (`thick_base` / `thin` / `none`) được vẽ **lọt lòng (inset) bên trong `frameMm`** để sau khi cắt thành phẩm vẫn đúng `54.0 × 86.0 mm` hoặc `60.0 × 90.0 mm`.
3. **Oversize Guard**: Nếu `photoWidthMm` & `photoHeightMm` (kể cả sau xoay 90°) vẫn vượt khổ giấy trừ lề, trả `LayoutError.itemExceedsPrintableArea(itemId:)` hoặc thu nhận `LayoutWarning` rõ ràng — không lặp vô hạn.
4. **Empty-Slot Gift Suggestion**: Nếu tờ cuối còn ít nhất 1 ô kích thước tối thiểu bằng ảnh chuẩn đơn hàng đang trống và `suggestEmptySlotGifts == true`, sinh tối đa 2 `EmptySlotSuggestion` để UI hỏi nhân viên có chèn ảnh lồng khung Giáng sinh/lễ hội tặng kèm không.

---

## 5. Quy Chuẩn Đường Cắt Tay Tối Ưu & Khổ Tùy Biến (Manual Cutting Optimization)

1. **Khổ khung ảnh & khổ giấy tùy biến (`mm` hoặc `cm`)**: Nhận tự do mọi kích thước `10.0...1500.0 mm` (khổ giấy) và `5.0...1500.0 mm` (khổ ảnh), kiểm tra ngưỡng vùng in trừ lề trước khi xếp và lưu trực tiếp vào `PrintPreset`.
2. **Bảo toàn dấu cắt sau nhát cắt đầu (`marginTicks`)**: Vạch cắt được đặt trong cả hai vùng lề đối diện (Trái/Phải và Trên/Dưới) ở đúng tọa độ cạnh trim box để khi thợ cắt rọc đi một dải giấy, mép giấy đối diện vẫn giữ nguyên vạch chuẩn cho thước/bàn xén.
3. **Đường cắt thẳng xuyên suốt (`fullThroughLines`)**: Kéo nét cắt mảnh dọc theo các khe giữa hàng/cột ra sát hai mép giấy, **tự động trừ bỏ (punch-out) đoạn đi ngang qua bên trong `frameMm` của bất kỳ bức ảnh nào** — bảo đảm 0% nét cắt đè lên mặt ảnh ngay cả khi sắp lệch ô trong `multi_size`.
4. **Khử trùng lặp đường cắt chung (`sharedCutLines`)**: Khi `gapBetweenPhotosMm == 0` (vd. Ảnh thẻ `3x4` 49 tấm/A4), các cạnh chung của hai ô kề nhau chỉ sinh **01 `CutMarkSegmentMm` duy nhất** (sai số tọa độ gộp `< 0.01 mm`), tránh tô đúp làm đậm vạch cắt và giúp cắt 1 nhát ăn đôi mép.
5. **Tối ưu hành lang cắt thẳng (`manualCutOptimization == true`)**: Trong `MultiSizeMaxRectsSolver`, ưu tiên nhóm các ảnh cùng chiều cao/chiều rộng vào dải guillotine đồng trục trước khi lấp góc dư nhằm tối thiểu hóa `straightCutLineCount` nhưng vẫn duy trì tỷ lệ dùng giấy trong dải **76.0% – 91.0%**.
6. **Chế độ tương phản kép & Nhãn lề (`highContrastDualTone` / `showMarginCutLabels`)**: Mọi nét cắt không xâm nhập vào ruột ảnh; nhãn thông số gọn (`Tờ X/Y • 210×297 mm • 60×90 mm • N nhát cắt • mã đơn batch`) chỉ đặt tại dải lề ngoài khi đủ chỗ (`margin >= 4.0 mm`).
