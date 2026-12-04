# Data Model: PrintCraft Studio (`001-unified-studio-2d-mvp`)

**Database Engine**: SQLite 3 (`WAL` mode, `foreign_keys = ON`, `FTS5`) via `GRDB.swift`  
**Database Path**: `~/Library/Application Support/PrintCraftStudio/db/studio.sqlite`  
**Rule**: **Zero-BLOB** — SQLite chỉ lưu dữ liệu có cấu trúc và tham chiếu tệp nhẹ; ảnh/PDF/mesh lưu dưới dạng macOS Security-Scoped Bookmarks hoặc tệp trên hệ thống tệp APFS.

---

## 1. Sơ Đồ Quan Hệ Thực Thể (ER Diagram)

```text
Customer (1) ────────< (N) PrintOrder (1) ────────< (N) OrderPhotoItem
                              │ (1)
                              ├────────< (N) OrderAddonItem >──── (1) ServiceItem
                              ├────────< (0..1) Order3DMetadata  [Phase 2/3 seam]
                              ├────────> (0..1) ServiceItem      [primaryServiceId]
                              ├────────> (0..1) PrintPreset      [presetId]
                              ├────────> (0..1) PrintTemplate    [templateId]
                              └────────> (0..1) PrinterConfiguration [targetPrinterId]

InstalledAIModel  (standalone registry cho 2D Upscalers + Phase 2 3D Models)
```

---

## 2. Canonical Entities, Fields, Types & Validation Rules

### 2.1. `Customer` (Bảng `customers` + `customers_fts`)

| Field | SQLite Type | Swift Type | Constraints & Validation Rules |
|---|---|---|---|
| `id` | `TEXT PRIMARY KEY` | `String` | Format `cust_<uuid>` (non-empty) |
| `fullName` | `TEXT NOT NULL` | `String` | Trimmed length `1...120` |
| `phone` | `TEXT NOT NULL` | `String` | Normalized digits/chars, length `6...24`, indexed |
| `zaloAccount` | `TEXT` | `String?` | Optional, length `<= 80` |
| `notes` | `TEXT` | `String?` | Optional preferences, length `<= 2000` |
| `customerSince` | `DATETIME NOT NULL` | `Date` | ISO-8601 UTC timestamp |
| `totalOrdersCount` | `INTEGER NOT NULL DEFAULT 0` | `Int` | `>= 0` (maintained transactionally) |
| `totalSpentVnd` | `INTEGER NOT NULL DEFAULT 0` | `Int64` | `>= 0` VND |
| `outstandingDebtVnd` | `INTEGER NOT NULL DEFAULT 0` | `Int64` | `>= 0` VND (sum of `unpaidAmountVnd` across active orders) |
| `lastOrderDate` | `DATETIME` | `Date?` | Nullable until first order |
| `updatedAt` | `DATETIME NOT NULL` | `Date` | Auto-updated on edit |

- **FTS5 Virtual Table (`customers_fts`)**: `fullName`, `phone`, `zaloAccount`, `notes` đồng bộ qua SQLite triggers (`INSERT`/`UPDATE`/`DELETE`) để tìm kiếm `< 100 ms`.

### 2.2. `PrintOrder` (Bảng `print_orders`)

| Field | SQLite Type | Swift Type | Constraints & Validation Rules |
|---|---|---|---|
| `id` | `TEXT PRIMARY KEY` | `String` | Whitelist regex `^ord_[a-zA-Z0-9_-]{8,40}$` |
| `orderCode` | `TEXT NOT NULL UNIQUE` | `String` | Mã hiển thị tại quầy (vd. `ORD-20261205-001`) |
| `orderName` | `TEXT NOT NULL` | `String` | Length `1...120` |
| `orderKind` | `TEXT NOT NULL DEFAULT 'photo_2d'` | `OrderKind` | Enum: `'photo_2d' \| 'model_3d' \| 'mixed'` |
| `customerId` | `TEXT REFERENCES customers(id) ON DELETE SET NULL` | `String?` | Optional FK |
| `status` | `TEXT NOT NULL DEFAULT 'new'` | `OrderStatus` | Enum: `'new' \| 'in_progress' \| 'printed' \| 'delivered'` |
| `paymentStatus` | `TEXT NOT NULL DEFAULT 'unpaid'` | `PaymentStatus` | Enum: `'paid' \| 'unpaid'` (derived/enforced: `unpaidAmountVnd == 0 ? 'paid' : 'unpaid'`) |
| `totalAmountVnd` | `INTEGER NOT NULL DEFAULT 0` | `Int64` | `>= 0` VND |
| `paidAmountVnd` | `INTEGER NOT NULL DEFAULT 0` | `Int64` | `0 <= paidAmountVnd <= totalAmountVnd` |
| `unpaidAmountVnd` | `INTEGER NOT NULL DEFAULT 0` | `Int64` | Computed `totalAmountVnd - paidAmountVnd`, `>= 0` |
| `paperSize` | `TEXT NOT NULL DEFAULT 'A4'` | `PaperSize` | Enum: `'A4' \| 'A5' \| '10x15' \| 'custom'` |
| `customPaperWidthMm` | `REAL` | `Double?` | Required `> 10.0 && <= 1500.0` when `paperSize == .custom` |
| `customPaperHeightMm` | `REAL` | `Double?` | Required `> 10.0 && <= 1500.0` when `paperSize == .custom` |
| `layoutMode` | `TEXT NOT NULL DEFAULT 'grid'` | `LayoutMode` | Enum: `'grid' \| 'repeat' \| 'single' \| 'multi_size' \| 'collage' \| 'batch'` |
| `gapBetweenPhotosMm` | `REAL NOT NULL DEFAULT 2.0` | `Double` | `0.0...50.0` |
| `marginTopMm` | `REAL NOT NULL DEFAULT 5.0` | `Double` | `0.0...100.0` |
| `marginBottomMm` | `REAL NOT NULL DEFAULT 5.0` | `Double` | `0.0...100.0` |
| `marginLeftMm` | `REAL NOT NULL DEFAULT 5.0` | `Double` | `0.0...100.0` |
| `marginRightMm` | `REAL NOT NULL DEFAULT 5.0` | `Double` | `0.0...100.0` |
| `bleedMarginMm` | `REAL NOT NULL DEFAULT 1.5` | `Double` | `0.0...20.0` |
| `hasCutLines` | `INTEGER NOT NULL DEFAULT 1` | `Bool` | Boolean `0 \| 1` |
| `cutLineStyle` | `TEXT NOT NULL DEFAULT 'margin_ticks'` | `CutLineStyle` | Enum: `'margin_ticks' \| 'full_through' \| 'shared_cut' \| 'corner_ticks'` |
| `cutLineThicknessPt` | `REAL NOT NULL DEFAULT 0.35` | `Double` | `0.25...1.0` pt |
| `cutLineContrastMode` | `TEXT NOT NULL DEFAULT 'high_contrast_dual_tone'` | `CutLineContrastMode` | Enum: `'dark_gray' \| 'high_contrast_dual_tone'` |
| `manualCutOptimization` | `INTEGER NOT NULL DEFAULT 1` | `Bool` | Boolean `0 \| 1` (ưu tiên dải cắt thẳng từ mép đến mép) |
| `showMarginCutLabels` | `INTEGER NOT NULL DEFAULT 1` | `Bool` | Boolean `0 \| 1` (nhãn mm/mã đơn ngoài lề giấy) |
| `primaryServiceId` | `TEXT REFERENCES service_items(id) ON DELETE SET NULL` | `String?` | Optional FK |
| `presetId` | `TEXT REFERENCES print_presets(id) ON DELETE SET NULL` | `String?` | Optional FK |
| `templateId` | `TEXT REFERENCES print_templates(id) ON DELETE SET NULL` | `String?` | Optional FK |
| `printTarget` | `TEXT NOT NULL DEFAULT 'export_pdf'` | `PrintTarget` | Enum: `'export_pdf' \| 'direct_print'` |
| `applyPrinterCalibrationToPdf` | `INTEGER NOT NULL DEFAULT 0` | `Bool` | Boolean `0 \| 1` (default `0` for portable PDF; direct print always applies) |
| `isInternalBatchRun` | `INTEGER NOT NULL DEFAULT 0` | `Bool` | `1` when `layoutMode == .batch` (`customerId = nil`, `totalAmountVnd = 0`) |
| `targetPrinterId` | `TEXT REFERENCES printer_configurations(id) ON DELETE SET NULL` | `String?` | Optional FK |
| `storageMode` | `TEXT NOT NULL DEFAULT 'bookmark_reference'` | `StorageMode` | Enum: `'bookmark_reference' \| 'archived_copy'` |
| `exportedPdfRelPath` | `TEXT` | `String?` | Relative path inside `projects/orders_2d/<id>/` |
| `purgedAt` | `DATETIME` | `Date?` | Timestamp when transient output/cache files were purged |
| `createdAt` | `DATETIME NOT NULL` | `Date` | UTC timestamp |
| `updatedAt` | `DATETIME NOT NULL` | `Date` | UTC timestamp |

**State Transitions (`OrderStatus`)**:
- `new` ⇄ `in_progress` ⇄ `printed` ⇄ `delivered` (nhân viên quầy được phép kéo thả tự do giữa các cột Kanban để xử lý in lại khi khách đổi ý; chỉ ghi nhận `deliveredAt`/`purgedAt` hợp lệ khi ở trạng thái `delivered`).

### 2.3. `OrderPhotoItem` (Bảng `order_photo_items`)

| Field | SQLite Type | Swift Type | Constraints & Validation Rules |
|---|---|---|---|
| `id` | `TEXT PRIMARY KEY` | `String` | `item_<uuid>` |
| `orderId` | `TEXT NOT NULL REFERENCES print_orders(id) ON DELETE CASCADE` | `String` | FK to `PrintOrder` |
| `serviceItemId` | `TEXT REFERENCES service_items(id) ON DELETE SET NULL` | `String?` | Optional FK for `multi_size`/`mixed` per-item billing (falls back to `PrintOrder.primaryServiceId`) |
| `sourceOriginOrderId` | `TEXT` | `String?` | Set in `batch` mode to label origin order after cutting |
| `sourcePathDisplay` | `TEXT NOT NULL` | `String` | Human-readable path/filename |
| `bookmarkData` | `BLOB` | `Data?` | macOS Security-Scoped Bookmark (~1–2 KB metadata token, NOT image content) |
| `archivedRelPath` | `TEXT` | `String?` | Populated only when `storageMode == .archived_copy` |
| `sourceKind` | `TEXT NOT NULL DEFAULT 'image'` | `PhotoSourceKind` | Enum: `'image' \| 'pdf_page'` |
| `pdfPageIndex` | `INTEGER` | `Int?` | 0-based page index (`>= 0`) when `sourceKind == .pdfPage` |
| `pixelWidth` | `INTEGER NOT NULL` | `Int` | `> 0` |
| `pixelHeight` | `INTEGER NOT NULL` | `Int` | `> 0` |
| `photoWidthMm` | `REAL NOT NULL` | `Double` | `5.0...1500.0` mm |
| `photoHeightMm` | `REAL NOT NULL` | `Double` | `5.0...1500.0` mm |
| `quantity` | `INTEGER NOT NULL DEFAULT 1` | `Int` | `1...5000` |
| `cropX` | `REAL NOT NULL DEFAULT 0.5` | `Double` | Normalized center `0.0...1.0` |
| `cropY` | `REAL NOT NULL DEFAULT 0.5` | `Double` | Normalized center `0.0...1.0` |
| `cropZoom` | `REAL NOT NULL DEFAULT 1.0` | `Double` | `1.0...10.0` |
| `brightness` | `REAL NOT NULL DEFAULT 0.0` | `Double` | `-100.0...100.0` |
| `contrast` | `REAL NOT NULL DEFAULT 0.0` | `Double` | `-100.0...100.0` |
| `temperature` | `REAL NOT NULL DEFAULT 0.0` | `Double` | `-100.0...100.0` |
| `colorPreset` | `TEXT NOT NULL DEFAULT 'none'` | `ColorPresetName` | Enum: `'none' \| 'bright_skin' \| 'clear' \| 'auto'` |
| `borderStyle` | `TEXT NOT NULL DEFAULT 'none'` | `BorderStyle` | Enum: `'thick_base' \| 'thin' \| 'none'` |
| `cornerRadiusMm` | `REAL NOT NULL DEFAULT 0.0` | `Double` | `0.0...50.0` (`0` = square) |
| `enableBleed` | `INTEGER NOT NULL DEFAULT 1` | `Bool` | Boolean `0 \| 1` |
| `frameStyleId` | `TEXT` | `String?` | Optional reference to `PrintTemplate.id` (50 seasonal frames) |
| `isPolaroidMini` | `INTEGER NOT NULL DEFAULT 0` | `Bool` | Boolean `0 \| 1` |
| `isGiftBonusSlot` | `INTEGER NOT NULL DEFAULT 0` | `Bool` | `1` when inserted as empty-slot gift bonus |
| `calculatedDpi` | `REAL NOT NULL` | `Double` | Computed `>= 0.0` (`min(pxW / (wMm/25.4), pxH / (hMm/25.4)) * cropZoom`) |
| `isBlurryWarning` | `INTEGER NOT NULL` | `Bool` | `calculatedDpi < 200.0` |
| `aiEnhanced` | `INTEGER NOT NULL DEFAULT 0` | `Bool` | Boolean `0 \| 1` |
| `aiEnhancementModel` | `TEXT NOT NULL DEFAULT 'none'` | `AIEnhancementModelKind` | Enum: `'none' \| 'real_esrgan' \| 'face_restore' \| 'seedvr2_3b_int8' \| 'seedvr2_3b_fp16' \| 'seedvr2_7b_q4'` |
| `enhancedCacheRelPath` | `TEXT` | `String?` | Relative path in `Caches/PrintCraftStudio/ai_temp/` |
| `slotOrder` | `INTEGER NOT NULL DEFAULT 0` | `Int` | `>= 0` (persisted manual drag-swap ordering) |

### 2.4. `ServiceItem` (Bảng `service_items`)

| Field | SQLite Type | Swift Type | Constraints & Validation Rules |
|---|---|---|---|
| `id` | `TEXT PRIMARY KEY` | `String` | `svc_<slug_or_uuid>` |
| `name` | `TEXT NOT NULL` | `String` | Length `1...100` (vd. `"In ảnh 10x15"`, `"Ảnh thẻ 3x4"`, `"Polaroid 6x9"`, `"Ép plastic"`) |
| `applicableKind` | `TEXT NOT NULL DEFAULT 'photo_2d'` | `OrderKind` | Enum: `'photo_2d' \| 'model_3d' \| 'mixed'` |
| `pricingUnit` | `TEXT NOT NULL DEFAULT 'per_photo'` | `PricingUnit` | Enum: `'per_photo' \| 'per_set' \| 'per_height_mm' \| 'per_volume_cm3'` |
| `unitPriceVnd` | `INTEGER NOT NULL` | `Int64` | `>= 0` |
| `tieredPriceThreshold` | `INTEGER` | `Int?` | Nullable; when set `>= 2` (vd. `50`) |
| `tieredUnitPriceVnd` | `INTEGER` | `Int64?` | Required `>= 0` when `tieredPriceThreshold != nil` |
| `defaultPhotoWidthMm` | `REAL NOT NULL` | `Double` | `5.0...1500.0` |
| `defaultPhotoHeightMm` | `REAL NOT NULL` | `Double` | `5.0...1500.0` |
| `defaultPaperSize` | `TEXT NOT NULL` | `PaperSize` | Enum: `'A4' \| 'A5' \| '10x15' \| 'custom'` |
| `defaultQuantityPerSet` | `INTEGER` | `Int?` | Nullable or `>= 1` (vd. `6` cho Ảnh thẻ 3x4) |
| `isAddon` | `INTEGER NOT NULL DEFAULT 0` | `Bool` | Boolean `0 \| 1` |

### 2.5. `OrderAddonItem` (Bảng `order_addon_items`)

| Field | SQLite Type | Swift Type | Constraints & Validation Rules |
|---|---|---|---|
| `id` | `TEXT PRIMARY KEY` | `String` | `addon_<uuid>` |
| `orderId` | `TEXT NOT NULL REFERENCES print_orders(id) ON DELETE CASCADE` | `String` | FK to `PrintOrder` |
| `serviceItemId` | `TEXT NOT NULL REFERENCES service_items(id) ON DELETE RESTRICT` | `String` | FK to `ServiceItem` (`isAddon == true`) |
| `quantity` | `INTEGER NOT NULL` | `Int` | `>= 1` |
| `appliedUnitPriceVnd` | `INTEGER NOT NULL` | `Int64` | Snapshot price at order time, `>= 0` |
| `lineTotalVnd` | `INTEGER NOT NULL` | `Int64` | `quantity * appliedUnitPriceVnd` |

### 2.6. `PrintPreset` (Bảng `print_presets`)

| Field | SQLite Type | Swift Type | Constraints & Validation Rules |
|---|---|---|---|
| `id` | `TEXT PRIMARY KEY` | `String` | `preset_<uuid>` |
| `presetName` | `TEXT NOT NULL` | `String` | Length `1...100` |
| `paperSize` | `TEXT NOT NULL` | `PaperSize` | Enum: `'A4' \| 'A5' \| '10x15' \| 'custom'` |
| `customPaperWidthMm` | `REAL` | `Double?` | Required if `paperSize == .custom`, `10.0...1500.0` |
| `customPaperHeightMm` | `REAL` | `Double?` | Required if `paperSize == .custom`, `10.0...1500.0` |
| `photoWidthMm` | `REAL NOT NULL` | `Double` | `5.0...1500.0` |
| `photoHeightMm` | `REAL NOT NULL` | `Double` | `5.0...1500.0` |
| `gapBetweenPhotosMm` | `REAL NOT NULL` | `Double` | `0.0...50.0` |
| `marginTopMm` | `REAL NOT NULL` | `Double` | `0.0...100.0` |
| `marginBottomMm` | `REAL NOT NULL` | `Double` | `0.0...100.0` |
| `marginLeftMm` | `REAL NOT NULL` | `Double` | `0.0...100.0` |
| `marginRightMm` | `REAL NOT NULL` | `Double` | `0.0...100.0` |
| `bleedMarginMm` | `REAL NOT NULL` | `Double` | `0.0...20.0` |
| `borderType` | `TEXT NOT NULL` | `BorderStyle` | Enum: `'thick_base' \| 'thin' \| 'none'` |
| `cornerRadiusMm` | `REAL NOT NULL` | `Double` | `0.0...50.0` |
| `hasCutLines` | `INTEGER NOT NULL` | `Bool` | Boolean `0 \| 1` |
| `cutLineStyle` | `TEXT NOT NULL DEFAULT 'margin_ticks'` | `CutLineStyle` | Enum: `'margin_ticks' \| 'full_through' \| 'shared_cut' \| 'corner_ticks'` |
| `cutLineThicknessPt` | `REAL NOT NULL DEFAULT 0.35` | `Double` | `0.25...1.0` pt |
| `cutLineContrastMode` | `TEXT NOT NULL DEFAULT 'high_contrast_dual_tone'` | `CutLineContrastMode` | Enum: `'dark_gray' \| 'high_contrast_dual_tone'` |
| `manualCutOptimization` | `INTEGER NOT NULL DEFAULT 1` | `Bool` | Boolean `0 \| 1` |
| `showMarginCutLabels` | `INTEGER NOT NULL DEFAULT 1` | `Bool` | Boolean `0 \| 1` |

### 2.7. `PrinterConfiguration` (Bảng `printer_configurations`)

| Field | SQLite Type | Swift Type | Constraints & Validation Rules |
|---|---|---|---|
| `id` | `TEXT PRIMARY KEY` | `String` | `printer_<uuid>` |
| `printerName` | `TEXT NOT NULL` | `String` | Length `1...120` |
| `driverName` | `TEXT NOT NULL` | `String` | CUPS / macOS Print Queue identifier |
| `iccProfileRelPath` | `TEXT` | `String?` | Relative path in `profiles/icc/` (`.icc` / `.icm`) |
| `outputColorSpace` | `TEXT NOT NULL DEFAULT 'srgb'` | `PrintColorSpace` | Enum: `'srgb' \| 'cmyk'` (for PDF export pipeline) |
| `offsetTopMm` | `REAL NOT NULL DEFAULT 0.0` | `Double` | `-25.0...25.0` mm (`measuredEdgeMm - 15.0` target inset) |
| `offsetBottomMm` | `REAL NOT NULL DEFAULT 0.0` | `Double` | `-25.0...25.0` mm (`measuredEdgeMm - 15.0` target inset) |
| `offsetLeftMm` | `REAL NOT NULL DEFAULT 0.0` | `Double` | `-25.0...25.0` mm (`measuredEdgeMm - 15.0` target inset) |
| `offsetRightMm` | `REAL NOT NULL DEFAULT 0.0` | `Double` | `-25.0...25.0` mm (`measuredEdgeMm - 15.0` target inset) |
| `defaultResolutionDpi` | `INTEGER NOT NULL DEFAULT 300` | `Int` | Allowed set: `{300, 600, 1200}` |
| `supportedPaperSizesJson` | `TEXT NOT NULL` | `[PaperSize]` | JSON array of supported `PaperSize` |

### 2.8. `PrintTemplate` (Bảng `print_templates`)

| Field | SQLite Type | Swift Type | Constraints & Validation Rules |
|---|---|---|---|
| `id` | `TEXT PRIMARY KEY` | `String` | `tpl_<slug>` |
| `templateName` | `TEXT NOT NULL` | `String` | Length `1...120` |
| `category` | `TEXT NOT NULL` | `TemplateCategory` | Enum: `'seasonal' \| 'photobooth' \| 'polaroid' \| 'identity_card' \| 'general'` |
| `seasonType` | `TEXT` | `SeasonType?` | Enum: `'christmas' \| 'tet' \| 'teachers_day' \| 'summer'` |
| `previewThumbnailRelPath` | `TEXT NOT NULL` | `String` | Bundle or `profiles/templates/` path |
| `paperSize` | `TEXT NOT NULL` | `PaperSize` | Enum: `'A4' \| 'A5' \| '10x15' \| 'custom'` |
| `layoutMode` | `TEXT NOT NULL` | `LayoutMode` | Enum: `'grid' \| 'repeat' \| 'single' \| 'multi_size' \| 'collage' \| 'batch'` |
| `defaultBorder` | `TEXT NOT NULL` | `BorderStyle` | Enum: `'thick_base' \| 'thin' \| 'none'` |
| `defaultCornerRadiusMm` | `REAL NOT NULL` | `Double` | `0.0...50.0` |
| `frameOverlayRelPath` | `TEXT` | `String?` | Vector SVG/PDF/PNG transparent frame asset |
| `isBuiltIn` | `INTEGER NOT NULL DEFAULT 1` | `Bool` | Boolean `0 \| 1` |

### 2.9. `InstalledAIModel` (Bảng `installed_ai_models`)

| Field | SQLite Type | Swift Type | Constraints & Validation Rules |
|---|---|---|---|
| `modelId` | `TEXT PRIMARY KEY` | `String` | e.g. `seedvr2-3b-mlx-int8`, `real-esrgan-x4-coreml`, `hunyuan3d-2mini-turbo` |
| `displayName` | `TEXT NOT NULL` | `String` | Human-friendly name |
| `category` | `TEXT NOT NULL` | `AIModelCategory` | Enum: `'upscale_2d' \| 'bg_remove' \| 'gen_3d'` |
| `runtime` | `TEXT NOT NULL` | `AIModelRuntime` | Enum: `'coreml' \| 'mlx_swift' \| 'python_mlx' \| 'python_mps' \| 'remote_colab'` |
| `downloadSourceUrl` | `TEXT` | `String?` | Pinned HF repo/revision URL |
| `expectedSha256` | `TEXT` | `String?` | 64-char hex SHA-256 digest (required for external downloads) |
| `estimatedDownloadMb` | `INTEGER NOT NULL` | `Int` | `>= 0` |
| `estimatedPeakRamGb` | `REAL NOT NULL` | `Double` | `>= 0.0` (used by `MemoryArbiter` vs 24 GB ceiling) |
| `requiresVaeTiling` | `INTEGER NOT NULL DEFAULT 0` | `Bool` | Forced `1` on 24 GB Mac for 7B / 1024+ models |
| `localRelPath` | `TEXT` | `String?` | Relative path inside `models/` root |
| `status` | `TEXT NOT NULL DEFAULT 'not_installed'` | `AIModelInstallStatus` | Enum: `'not_installed' \| 'downloading' \| 'verifying' \| 'ready' \| 'corrupted' \| 'phase2_planned'` |

### 2.10. `Order3DMetadata` (Bảng `order_3d_metadata` — Seam cho Giai đoạn 2 & 3)

| Field | SQLite Type | Swift Type | Constraints & Validation Rules |
|---|---|---|---|
| `orderId` | `TEXT PRIMARY KEY REFERENCES print_orders(id) ON DELETE CASCADE` | `String` | FK to `PrintOrder` |
| `projectRefId` | `TEXT NOT NULL` | `String` | Regex `^proj_[0-9]{4}$` |
| `modelEngineId` | `TEXT` | `String?` | Reference to `InstalledAIModel.modelId` |
| `targetHeightMm` | `REAL` | `Double?` | `10.0...500.0` mm |
| `estimatedVolumeCm3` | `REAL` | `Double?` | `>= 0.0` |
| `partCount` | `INTEGER NOT NULL DEFAULT 1` | `Int` | `>= 1` (Phase 3 Manifold splits) |
| `connectorToleranceMm` | `REAL` | `Double?` | `0.05...1.0` mm (Phase 3 pegs/joints) |
| `manifestRelPath` | `TEXT` | `String?` | Path inside `projects/models_3d/<projectRefId>/` |

### 2.11. `AppPreferences` (`@AppStorage` / `UserDefaults` + macOS Keychain cho bí mật)

| Field | Backing Store | Swift Type | Constraints & Validation Rules |
|---|---|---|---|
| `appearanceMode` | `UserDefaults` | `AppearanceMode` | Enum: `'system' \| 'light' \| 'dark'` (default `'system'`; `Canvas1to1View` luôn giữ nền giấy trắng `#FFFFFF`) |
| `language` | `UserDefaults` | `AppLanguage` | Enum: `'vi' \| 'en'` (default `'vi'` — Tiếng Việt ưu tiên hàng đầu) |
| `measurementDisplayUnit` | `UserDefaults` | `MeasurementUnit` | Enum: `'mm' \| 'cm'` (default `'mm'`, quy đổi `1 cm = 10.0 mm`) |
| `respectLowPowerMode` | `UserDefaults` | `Bool` | Default `true` (tự giảm luồng nền khi MacBook chạy pin/nhiệt cao) |
| `externalStorageRootBookmark` | `UserDefaults` | `Data?` | Optional Security-Scoped Bookmark cho `projects/` & `models/` trên SSD ngoài |
| `geminiConnectorMode` | `UserDefaults` | `GeminiConnectorMode` | Enum: `'disabled' \| 'agy_google_one_pro' \| 'gemini_api_key'` (default `'disabled'` ở Phase 1, kích hoạt Phase 2) |
| `confirmedAgyBinaryPath` | `UserDefaults` | `String?` | Chỉ chọn cục bộ qua `NSOpenPanel`, cấm gán qua HTTP API |
| `cloudPrivacyConsentRequired` | `UserDefaults` | `Bool` | Default `true` (bắt buộc xác nhận trước khi gửi ảnh khách ra khỏi Mac) |
| `geminiApiKey` | `macOS Keychain` | `String?` | Service `com.printcraft.studio.gemini`, tuyệt đối không lưu plain text trong SQLite/JSON |
