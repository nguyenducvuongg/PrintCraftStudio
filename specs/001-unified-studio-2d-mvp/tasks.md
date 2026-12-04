---
description: "Dependency-ordered implementation tasks for PrintCraft Studio Phase 1 (001-unified-studio-2d-mvp)"
---

# Tasks: PrintCraft Studio — Shop Ops Core & 2D Photo Print Studio (Phase 1 MVP)

**Input**: Design documents from `/specs/001-unified-studio-2d-mvp/`  
**Prerequisites**: [plan.md](file:///Users/nguyenducvuong/Documents/2-3D_printer_project/specs/001-unified-studio-2d-mvp/plan.md), [spec.md](file:///Users/nguyenducvuong/Documents/2-3D_printer_project/specs/001-unified-studio-2d-mvp/spec.md), [research.md](file:///Users/nguyenducvuong/Documents/2-3D_printer_project/specs/001-unified-studio-2d-mvp/research.md), [data-model.md](file:///Users/nguyenducvuong/Documents/2-3D_printer_project/specs/001-unified-studio-2d-mvp/data-model.md), [contracts/](file:///Users/nguyenducvuong/Documents/2-3D_printer_project/specs/001-unified-studio-2d-mvp/contracts/), [quickstart.md](file:///Users/nguyenducvuong/Documents/2-3D_printer_project/specs/001-unified-studio-2d-mvp/quickstart.md)

**Tests**: Bắt buộc theo Nguyên lý V của Hiến pháp (TDD Red-Green-Refactor cho toàn bộ logic Core, Shop, Layout, Render/Print, AI MemoryArbiter & 3DBridge seam).

**Organization**: Sắp xếp theo thứ tự User Story (`US1` → `US6`) trong [spec.md](file:///Users/nguyenducvuong/Documents/2-3D_printer_project/specs/001-unified-studio-2d-mvp/spec.md) để mỗi story có thể kiểm thử độc lập và bàn giao tăng tiến.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Khởi tạo cấu trúc SwiftPM đa module và bộ cấu hình dự án macOS 15+ Apple Silicon

- [ ] T001 Create Swift Package manifest `Package.swift` defining 6 targets (`PrintCraftCore`, `PrintCraftShop`, `PrintCraft2DEngine`, `PrintCraftAI`, `PrintCraft3DBridge`, `PrintCraftApp`) and test targets with `GRDB.swift` and `mlx-swift` dependencies
- [ ] T002 [P] Create directory skeleton across `Sources/` and `Tests/` matching `plan.md` layout in `Sources/` and `Tests/`
- [ ] T003 [P] Add Swift formatting/lint configuration `.swiftlint.yml` and `.swiftformat` enforcing Swift 6 strict concurrency rules at repository root

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Hạ tầng lõi bắt buộc hoàn thành trước toàn bộ User Story (Domain models, lưu trữ bảo mật, SQLite WAL+FTS5, MemoryArbiter, Model Hub)

**⚠️ CRITICAL**: Mọi task của US1–US6 chỉ bắt đầu sau khi Phase 2 vượt qua `swift test`.

- [ ] T004 [P] Write failing unit tests for `IDValidator`, `StoragePaths`, `SecurityScopedBookmarkService`, and `APFSCoWHelper` in `Tests/PrintCraftCoreTests/StorageAndSecurityTests.swift`
- [ ] T005 [P] Write failing unit tests for `MemoryArbiter` single-heavy-model lock, idle unload, budget enforcement, and `MacBookResourceMonitor` thermal/Low-Power-Mode throttling in `Tests/PrintCraftCoreTests/MemoryArbiterTests.swift`
- [ ] T006 [P] Implement `PrintCraftCore` domain entities and enums enforcing canonical field constraints (`Customer.id`, `Customer.fullName`, `Customer.phone`, `Customer.zaloAccount`, `Customer.notes`, `Customer.totalOrdersCount`, `Customer.totalSpentVnd`, `Customer.outstandingDebtVnd`, `PrintOrder.id`, `PrintOrder.orderCode`, `PrintOrder.orderName`, `PrintOrder.orderKind`, `PrintOrder.status`, `PrintOrder.paymentStatus`, `PrintOrder.paperSize`, `PrintOrder.customPaperWidthMm`, `PrintOrder.customPaperHeightMm`, `PrintOrder.layoutMode`, `PrintOrder.hasCutLines`, `PrintOrder.cutLineStyle`, `PrintOrder.cutLineThicknessPt`, `PrintOrder.cutLineContrastMode`, `PrintOrder.manualCutOptimization`, `PrintOrder.showMarginCutLabels`, `PrintOrder.printTarget`, `PrintOrder.applyPrinterCalibrationToPdf`, `PrintOrder.isInternalBatchRun`, `PrintOrder.storageMode`, `OrderPhotoItem.id`, `OrderPhotoItem.serviceItemId`, `OrderPhotoItem.sourceKind`, `OrderPhotoItem.pdfPageIndex`, `OrderPhotoItem.borderStyle`, `OrderPhotoItem.colorPreset`, `OrderPhotoItem.aiEnhancementModel`, `ServiceItem.pricingUnit`, `PrintPreset.cutLineStyle`, `PrintPreset.cutLineThicknessPt`, `PrintPreset.cutLineContrastMode`, `PrintPreset.manualCutOptimization`, `PrintPreset.showMarginCutLabels`, `PrinterConfiguration.outputColorSpace`, `Order3DMetadata.projectRefId`, `Order3DMetadata.targetHeightMm`, `Order3DMetadata.estimatedVolumeCm3`, `Order3DMetadata.partCount`, `Order3DMetadata.connectorToleranceMm`, `AppPreferences.appearanceMode`, `AppPreferences.language`, `AppPreferences.measurementDisplayUnit`, `AppPreferences.respectLowPowerMode`, `AppPreferences.geminiConnectorMode`, `AppPreferences.cloudPrivacyConsentRequired`) per [data-model.md](../data-model.md) in `Sources/PrintCraftCore/Models/`
- [ ] T007 [P] Implement `StoragePaths` (Application Support, Caches, external SSD configurable root), `IDValidator` (`^ord_[a-zA-Z0-9_-]{8,40}$`, `^proj_[0-9]{4}$`), `SecurityScopedBookmarkService`, and `APFSCoWHelper` (`clonefile`) in `Sources/PrintCraftCore/Storage/`
- [ ] T008 Implement `MemoryArbiter` actor (24 GB Unified Memory budget `<= 17.5 GB`, single active heavy AI slot, idle cleanup) and `MacBookResourceMonitor` (`ProcessInfo.thermalState`, memory pressure source, `isLowPowerModeEnabled`) in `Sources/PrintCraftCore/Memory/`
- [ ] T009 Write failing unit tests for GRDB WAL+FTS5 migrations and initial seed catalog in `Tests/PrintCraftShopTests/DatabaseMigrationTests.swift`
- [ ] T010 Implement `AppDatabase` (`GRDB` WAL + `foreign_keys = ON` + `customers_fts` triggers + all 10 tables + initial seed data for 5 services including `Polaroid Mini 54x86`, 4 presets, and 50 seasonal/ID/Polaroid/Photobooth templates) per [data-model.md](../data-model.md) and [ShopRepositoryContract.md](../contracts/ShopRepositoryContract.md) in `Sources/PrintCraftShop/Database/AppDatabase.swift`
- [ ] T011 Write failing unit tests for SHA-256 verification and model catalog integrity in `Tests/PrintCraftAITests/ModelHubTests.swift`
- [ ] T012 Implement `ModelCatalog` and `Sha256VerifiedDownloader` enforcing constraints on `InstalledAIModel.modelId`, `InstalledAIModel.category`, `InstalledAIModel.runtime`, `InstalledAIModel.expectedSha256`, `InstalledAIModel.estimatedDownloadMb`, `InstalledAIModel.estimatedPeakRamGb`, `InstalledAIModel.requiresVaeTiling`, `InstalledAIModel.status` per [data-model.md](../data-model.md) and [AIEnhancementContract.md](../contracts/AIEnhancementContract.md) in `Sources/PrintCraftAI/ModelHub/`

**Checkpoint**: Nền tảng Core, DB và MemoryArbiter sẵn sàng — toàn bộ test Phase 2 xanh (`swift test --filter "PrintCraftCoreTests|DatabaseMigrationTests|ModelHubTests"`).

---

## Phase 3: User Story 1 — Luồng Dàn Trang 4 Bước, Tiếp Nhận Đa Nguồn & Xem Trước 1:1 (Priority: P1) 🎯 MVP

**Goal**: Cho phép khởi tạo đơn hàng 2D theo 4 bước, kéo thả ảnh/thư mục/PDF, hiển thị khung xem trước tỷ lệ 1:1 kèm chỉ số tờ in và hoán đổi vị trí ảnh trực tiếp.

**Independent Test**: Tạo đơn mới, kéo thả thư mục ảnh + PDF, thay đổi khổ giấy/viền, kéo hoán đổi 2 ảnh và xác nhận số tờ + tỷ lệ giấy thừa cập nhật tức thì mà không nhân bản tệp gốc.

### Tests for User Story 1

- [ ] T013 [P] [US1] Write failing tests for order creation, bookmark photo ingestion, and slot reordering (`OrderPhotoItem.slotOrder`, `PrintOrder.storageMode`) in `Tests/PrintCraftShopTests/OrderIngestionAndReorderTests.swift`
- [ ] T014 [P] [US1] Write failing tests for stale bookmark detection and relinking error handling in `Tests/PrintCraftCoreTests/BookmarkRelinkTests.swift`

### Implementation for User Story 1

- [ ] T015 [P] [US1] Implement `OrderIntakeService` supporting folder recursion, corrupt-file isolation, HEIC cache thumbnail generation (`~20 KB`), and Security-Scoped Bookmark creation in `Sources/PrintCraft2DEngine/Imaging/OrderIntakeService.swift`
- [ ] T016 [US1] Implement `createOrder`, `fetchOrder`, `addPhotoItems`, and `reorderPhotoSlots` in `Sources/PrintCraftShop/Repositories/GRDBShopRepository+Orders.swift` enforcing `PrintOrder.id`, `PrintOrder.orderCode`, `PrintOrder.orderName`, `OrderPhotoItem.slotOrder` per [data-model.md](../data-model.md)
- [ ] T017 [US1] Implement Apple HIG unified app shell (`NavigationSplitView` + vibrancy + `.inspector`, Light/Dark/System theme switcher, Vietnamese-default/English `Localizable.xcstrings`, 4-step workflow bar, Onboarding Workflow overlay, drag-and-drop dropzone, and real-time metrics HUD) in `Sources/PrintCraftApp/App/NavigationShellView.swift`, `Sources/PrintCraftApp/Resources/Localizable.xcstrings`, and `Sources/PrintCraftApp/PhotoStudio2D/PhotoWorkspaceView.swift`
- [ ] T018 [US1] Implement interactive 1:1 `Canvas1to1View` (preserving true-white `#FFFFFF` sheet surface in Dark Mode, safe margin, dual-tone cut marks, numbered cut sequence overlay, corner radii, and drag-to-swap slot interaction) in `Sources/PrintCraftApp/PhotoStudio2D/Canvas1to1View.swift`

**Checkpoint**: User Story 1 hoạt động độc lập — nhân viên hoàn thành quy trình 4 bước từ tiếp nhận dữ liệu đến xem trước 1:1 và hoán đổi ảnh.

---

## Phase 4: User Story 2 — Dàn Trang Tự Động 6 Chế Độ, Multi-Size Tối Ưu Giấy & Lô 1.000 Ảnh (Priority: P1)

**Goal**: Bố cục tự động chính xác theo milimet cho 6 chế độ (`grid`, `repeat`, `single`, `multi_size`, `collage`, `batch`), đạt 76–91% diện tích giấy ở `multi_size` và xử lý 1.000 ảnh 6×9 cm → 112 tờ A4.

**Independent Test**: Chạy `PrintCraft2DEngineTests` kiểm chứng đủ 6 chế độ, benchmark 1.000 ảnh 6×9 cm → 112 tờ A4, và bài test dồn khổ hỗn hợp đạt hiệu suất 76%–91%.

### Tests for User Story 2

- [ ] T019 [P] [US2] Write failing unit & benchmark tests for `GridSolver` (1,000 photos 60x90 mm -> 112 A4 sheets `< 250 ms`), custom frame/paper (`63x88 mm` on `130x190 mm`), `CutMarksGenerator` (`marginTicks`, `fullThroughLines` avoiding photo interiors, deduplicated `sharedCutLines` at `gap == 0`), `Repeat`, `Single`, and oversize guard in `Tests/PrintCraft2DEngineTests/GridAndBasicLayoutTests.swift`
- [ ] T020 [P] [US2] Write failing unit tests for `MultiSizeMaxRectsSolver` (5x 60x90 + 3x 130x180 and 100x150 + 60x90 + 30x40 achieving 76%–91% paper utilization with `manualCutOptimization = true` and `straightCutLineCount`) and `BatchCollector` (`originOrderId`) in `Tests/PrintCraft2DEngineTests/MultiSizeAndBatchTests.swift`

### Implementation for User Story 2

- [ ] T021 [P] [US2] Implement `UnitConverter` (`pointsPerMm = 72.0 / 25.4`), `PaperRegistry` (`A4`, `A5`, `10x15`, `custom`), and `CutMarksGenerator` (4 `CutLineStyle` modes, deduplicated shared seams, photo-interior punch-out for `fullThroughLines`, `straightCutLineCount`) per [LayoutEngineContract.md](../contracts/LayoutEngineContract.md) in `Sources/PrintCraft2DEngine/Geometry/`
- [ ] T022 [P] [US2] Implement `GridSolver`, `RepeatSolver`, `SingleSolver`, and `BatchCollector` respecting `PrintOrder.paperSize`, `PrintOrder.customPaperWidthMm`, `PrintOrder.customPaperHeightMm`, `PrintOrder.layoutMode`, `PrintOrder.gapBetweenPhotosMm`, `PrintOrder.marginTopMm`, `PrintOrder.marginBottomMm`, `PrintOrder.marginLeftMm`, `PrintOrder.marginRightMm`, `PrintOrder.bleedMarginMm`, `PrintOrder.cutLineStyle`, `PrintOrder.manualCutOptimization`, `OrderPhotoItem.photoWidthMm`, `OrderPhotoItem.photoHeightMm`, `OrderPhotoItem.quantity`, `OrderPhotoItem.cornerRadiusMm` per [data-model.md](../data-model.md) in `Sources/PrintCraft2DEngine/Layout/BasicLayoutSolvers.swift`
- [ ] T023 [US2] Implement `MultiSizeMaxRectsSolver` (MaxRects-BSSF + 0°/90° rotation + guillotine straight-cut corridor optimization for manual hand cutting + oversize guard) per [LayoutEngineContract.md](../contracts/LayoutEngineContract.md) in `Sources/PrintCraft2DEngine/Layout/MultiSizeMaxRectsSolver.swift`
- [ ] T024 [US2] Implement UI configuration panel for 6 layout modes, custom photo frame & custom paper sizes (`mm`/`cm`), borders, corner radius, gap, margin, bleed, manual cut-line style selector (`marginTicks`, `fullThroughLines`, `sharedCutLines`, `cornerTicks`), contrast/thickness/margin-label toggles, and batch multi-order selector in `Sources/PrintCraftApp/PhotoStudio2D/LayoutConfigSidebarView.swift`

**Checkpoint**: User Story 2 đạt chuẩn thương mại — 1.000 ảnh → 112 tờ A4 và `multi_size` tối ưu 76%–91% diện tích giấy.

---

## Phase 5: User Story 3 — Xuất PDF 300 DPI, In Thẳng 1:1, Căn Lề Cơ Học & Quản Lý Màu ICC (Priority: P1)

**Goal**: Xuất PDF streaming 300 DPI (< 2 phút, < 600 MB RAM cho 1.000 ảnh), in Test Sheet căn lề bù 4 cạnh (mm), khóa tỷ lệ 1:1 khi in thẳng, và hỗ trợ ColorSync ICC Soft Proofing.

**Independent Test**: Xuất PDF kiểm tra MediaBox/TrimBox sai số `<= 0.1 mm`, kiểm tra offset căn lề 4 cạnh, chạy benchmark 1.000 ảnh `< 120s` / `< 600 MB` RAM, và bật/tắt Soft Proofing trên một ICC Profile mẫu.

### Tests for User Story 3

- [ ] T025 [P] [US3] Write failing tests for 1:1 mm PDF MediaBox/TrimBox accuracy (`<= 0.1 mm` on A4 & custom `130x190 mm`), bleed clipping `min(bleed, gap/2)`, dual-tone cut marks + non-overlapping margin cut labels, rigid 4-edge margin calibration `(offsetRightMm - offsetLeftMm)/2` / `(offsetTopMm - offsetBottomMm)/2` (`PrinterConfiguration.offsetTopMm`, `PrinterConfiguration.offsetBottomMm`, `PrinterConfiguration.offsetLeftMm`, `PrinterConfiguration.offsetRightMm`, `PrinterConfiguration.outputColorSpace`, `PrinterConfiguration.defaultResolutionDpi`, `PrintOrder.applyPrinterCalibrationToPdf`), and CMYK/sRGB PDF OutputIntent in `Tests/PrintCraft2DEngineTests/PdfAccuracyAndCalibrationTests.swift`
- [ ] T026 [P] [US3] Write failing streaming performance & memory ceiling test (1,000 photos 60x90 mm -> 112 A4 PDF pages `< 120s`, peak resident memory `< 600 MB`) in `Tests/PrintCraft2DEngineTests/StreamingPdfBenchmarkTests.swift`

### Implementation for User Story 3

- [ ] T027 [P] [US3] Implement `CalibrationTestSheetGenerator` (15.0 mm inset reference rect) and `ColorSyncSoftProofing` (ICC `CGColorSpace` Soft Proofing + `sRGB`/`CMYK` PDF conversion per `PrinterConfiguration.outputColorSpace`) per [RenderAndPrintContract.md](../contracts/RenderAndPrintContract.md) in `Sources/PrintCraft2DEngine/Imaging/ColorSyncSoftProofing.swift` and `Sources/PrintCraft2DEngine/Printing/CalibrationTestSheetGenerator.swift`
- [ ] T028 [US3] Implement `StreamingPdfExporter` using `CGPDFContextCreateWithURL`, `CGImageSourceCreateThumbnailAtIndex` inside `autoreleasepool`, corner-radius clipping, `min(bleed, gap/2)` bleed clamping, dual-tone cut marks (`highContrastDualTone` / `darkGray`) + margin-clipped `showMarginCutLabels`, `outputColorSpace` (`sRGB`/`CMYK`), and optional rigid 4-edge calibration shift (`applyPrinterCalibration`) in `Sources/PrintCraft2DEngine/Printing/StreamingPdfExporter.swift`
- [ ] T029 [US3] Implement `DirectPrintManager` wrapping `NSPrintOperation` (`scalingFactor = 1.0`, pagination `.clip`, 1-sheet trial reminder flow) and `PrinterConfiguration` CRUD (`PrinterConfiguration.printerName`, `offsetTopMm/BottomMm/LeftMm/RightMm`) per [data-model.md](../data-model.md) in `Sources/PrintCraft2DEngine/Printing/DirectPrintManager.swift`
- [ ] T030 [US3] Build Printer & Color Management UI (Test Sheet printer, 4-edge mm calibration inputs, ICC Profile picker, Soft Proofing toggle, 1-sheet trial prompt) in `Sources/PrintCraftApp/Printers/PrinterCalibrationView.swift`

**Checkpoint**: User Story 3 hoàn chỉnh — PDF và máy in thật giữ đúng kích thước mm 1:1 và chuẩn màu màn hình.

---

## Phase 6: User Story 4 — Mẫu Chuyên Biệt (Ảnh Thẻ 3x4, Polaroid, Photobooth & 50 Khung Theo Mùa) (Priority: P2)

**Goal**: Tự động hóa ảnh thẻ 3x4 (49 tấm/A4 & xoay ngang 10 tấm/10x15), Polaroid mini (10 tấm/A4, đổi nhanh viền chân dày/mỏng), Dải Photobooth 4 ảnh, 50 khung Giáng sinh/lễ hội giữ tỷ lệ và gợi ý ô trống tặng khách.

**Independent Test**: Kiểm thử số lượng ô đúng 49 (3x4 trên A4), 10 xoay ngang (3x4 trên 10x15), 10 (Polaroid mini trên A4), 4 khung dọc (Photobooth), đủ 50 template và không méo khung khi đổi cỡ ảnh.

### Tests for User Story 4

- [ ] T031 [P] [US4] Write failing tests for ID 3x4 (49/A4 shared-cutline, 36/A4 safe-margin, 10 rotated/10x15), Polaroid Mini (`54x86 mm` 10/A4 inset border) vs Polaroid 6x9 (9/A4), Photobooth 4-strip, 50 seasonal template seed invariants (`PrintTemplate.templateName`, `PrintTemplate.category`, `PrintTemplate.seasonType`, `PrintTemplate.paperSize`, `PrintTemplate.layoutMode`, `PrintTemplate.defaultBorder`, `PrintTemplate.defaultCornerRadiusMm`), and empty-slot gift suggestions in `Tests/PrintCraft2DEngineTests/SpecializedTemplatesTests.swift`

### Implementation for User Story 4

- [ ] T032 [P] [US4] Generate and bundle the 50 Christmas/seasonal overlay vector/PNG assets (explicitly including the 8 flagship themes from spec) with `SeasonalFrameBundle` loader in `Sources/PrintCraft2DEngine/Resources/SeasonalFrames/`
- [ ] T033 [US4] Implement `SpecializedTemplateSolver` (ID 3x4 auto-rotate, Polaroid Mini 1-click `thick_base`/`thin` toggle, Photobooth 4-strip, aspect-preserving 9-slice/vector frame scaling, empty-slot gift suggestion detection) in `Sources/PrintCraft2DEngine/Layout/SpecializedTemplateSolver.swift`
- [ ] T034 [US4] Build Template Gallery, Seasonal Frame Picker, 1-click Polaroid border toggle, and Empty-Slot Gift Suggestion banner UI in `Sources/PrintCraftApp/PhotoStudio2D/TemplateGalleryView.swift`

**Checkpoint**: User Story 4 hoàn chỉnh — các sản phẩm bán lẻ phổ thông (ảnh thẻ, Polaroid, Photobooth, thiệp mùa vụ) tạo đơn trong 1 chạm.

---

## Phase 7: User Story 5 — Chỉnh Ảnh Không Phá Hủy, PDF Thiệp Mời, Cảnh Báo Mờ & Làm Nét AI (SeedVR2 + Core ML) (Priority: P2)

**Goal**: Crop & Pan đúp chuột, chỉnh sắc độ + mẫu `Da sáng`/`Trong trẻo` + đồng bộ hàng loạt giữ nguyên file gốc, cảnh báo `< 200 DPI`, bóc tách PDF thiệp mời sắc nét, và làm nét AI 2 mức (Core ML nhanh + MLX-Swift `SeedVR2` với thanh so sánh Trước/Sau giữ màu LAB).

**Independent Test**: Kiểm thử tính DPI < 200 bật cảnh báo, chỉnh sửa đồng bộ không sửa tệp gốc, bóc tách PDF giữ vector, và pipeline AI + LAB color matching tuân thủ khóa đơn luồng của `MemoryArbiter`.

### Tests for User Story 5

- [ ] T035 [P] [US5] Write failing tests for `DpiAnalyzer` (`< 200 DPI` flagging `OrderPhotoItem.calculatedDpi` / `OrderPhotoItem.isBlurryWarning`), `CoreImageAdjustmentPipeline` parameter bounds (`OrderPhotoItem.cropX`, `cropY`, `cropZoom`, `brightness`, `contrast`, `temperature`), and non-destructive original file hash invariance in `Tests/PrintCraft2DEngineTests/ImageAdjustmentAndDpiTests.swift`
- [ ] T036 [P] [US5] Write failing tests for `PdfPageExtractor` multi-page parsing/rotation and `LabColorMatcher` color preservation + `MemoryArbiter` serialization in `Tests/PrintCraftAITests/UpscalerAndPdfExtractTests.swift`

### Implementation for User Story 5

- [ ] T037 [P] [US5] Implement `DpiAnalyzer`, `CoreImageAdjustmentPipeline` (Metal `CIFilter` chain with `Auto`, `Da sáng`, `Trong trẻo`), and `PdfPageExtractor` (`PDFKit`) per [RenderAndPrintContract.md](../contracts/RenderAndPrintContract.md) in `Sources/PrintCraft2DEngine/Imaging/`
- [ ] T038 [P] [US5] Implement `FastBatchCoreMLUpscaler` (Core ML `Real-ESRGAN`/`GFPGAN` on ANE) and `LabColorMatcher` in `Sources/PrintCraftAI/Upscalers/`
- [ ] T039 [US5] Implement `SeedVR2MLXUpscaler` (native `MLX-Swift` supporting `seedvr2-3b-mlx-int8`, `seedvr2-3b-mlx-fp16`, and `seedvr2-7b-q4` with mandatory VAE tiling, `MemoryArbiter` slot lease, and `Task.isCancelled` support) per [AIEnhancementContract.md](../contracts/AIEnhancementContract.md) in `Sources/PrintCraftAI/Upscalers/SeedVR2MLXUpscaler.swift`
- [ ] T040 [US5] Implement `applyColorAdjustmentsToAllItems` in `Sources/PrintCraftShop/Repositories/GRDBShopRepository+Items.swift`
- [ ] T041 [US5] Build double-click `CropPanOverlayView`, `ColorAdjustmentPanelView`, blurry-photo badge w/ 3 quick-fix actions, and `AIUpscaleCompareView` (split Before/After slider + tier selector) in `Sources/PrintCraftApp/PhotoStudio2D/`

**Checkpoint**: User Story 5 hoàn chỉnh — toàn bộ chỉnh màu, PDF vector thiệp mời và làm nét AI 2 mức hoạt động cục bộ không chạm file gốc.

---

## Phase 8: User Story 6 — Kanban 4 Cột, CRM Khách Quen, Bảng Giá Bậc Thang, Preset, Sao Lưu & Seam 3D (Priority: P2)

**Goal**: Hoàn thiện điều phối xưởng (Kanban 4 cột + lọc `Chưa thu tiền`, CRM FTS5 + nhân bản đơn 1 chạm, bảng giá bậc thang & phụ phí, Preset, sao lưu DB & dọn tệp tạm tối ưu MacBook, cộng giao diện Model Hub & seam Giai đoạn 2–3 trung thực).

**Independent Test**: Kiểm thử giá bậc thang 49 vs 50 ảnh + phụ phí Ép plastic, lọc Kanban `Chưa thu tiền`, tìm CRM `< 100 ms`, nhân bản đơn cũ, sao lưu/khôi phục SQLite, và dọn rác giữ nguyên lịch sử CRM.

### Tests for User Story 6

- [ ] T042 [P] [US6] Write failing tests for `TieredPricingCalculator` including multi-size per-item service grouping and non-billable `batch` run isolation (`ServiceItem.pricingUnit`, `ServiceItem.unitPriceVnd`, `tieredPriceThreshold`, `tieredUnitPriceVnd`, `defaultPhotoWidthMm`, `defaultPhotoHeightMm`, `defaultPaperSize`, `defaultQuantityPerSet`, `OrderPhotoItem.serviceItemId`, `OrderAddonItem.quantity`, `appliedUnitPriceVnd`, `lineTotalVnd`, `PrintOrder.isInternalBatchRun`, `PrintOrder.totalAmountVnd`, `paidAmountVnd`, `unpaidAmountVnd`) in `Tests/PrintCraftShopTests/TieredPricingTests.swift`
- [ ] T043 [P] [US6] Write failing tests for CRM FTS5 search (`< 100 ms`), Kanban debt filter, 1-click `cloneOrder` (with `PrintPreset` constraints: `presetName`, `paperSize`, `customPaperWidthMm`, `customPaperHeightMm`, `photoWidthMm`, `photoHeightMm`, `gapBetweenPhotosMm`, `marginTopMm`, `marginBottomMm`, `marginLeftMm`, `marginRightMm`, `bleedMarginMm`, `borderType`, `cornerRadiusMm`, `cutLineStyle`, `cutLineThicknessPt`, `cutLineContrastMode`, `manualCutOptimization`, `showMarginCutLabels`), `SQLiteBackupService`, and `DeliveredOrderPurgeService` in `Tests/PrintCraftShopTests/CRMAndMaintenanceTests.swift`
- [ ] T044 [P] [US6] Write failing contract tests for `PrintCraft3DBridge` environment probe, macOS open-source 3D model catalog (`Model3DEngineKind`), full `form3d` 5-step Studio & 4-step Lite Mode seam types (`Studio3DStep`, `TurnaroundSheetCalibration`, `ViewportShadingMode`), and `GeminiCreativeStudioProtocol` (`GeminiConnectorMode`, `PrintStylePreset`, mandatory opt-in `CloudPrivacyConsentToken`) in `Tests/PrintCraft3DBridgeTests/SeamContractTests.swift`

### Implementation for User Story 6

- [ ] T045 [P] [US6] Implement `TieredPricingCalculator` and `ReceiptFormatter` per [ShopRepositoryContract.md](../contracts/ShopRepositoryContract.md) in `Sources/PrintCraftShop/Pricing/`
- [ ] T046 [P] [US6] Implement `SQLiteBackupService` (daily `sqlite3_backup`, 14-copy rotation, `.zip`/iCloud export) and `DeliveredOrderPurgeService` (14/30-day artifact cleanup preserving CRM/pricing) in `Sources/PrintCraftShop/Maintenance/`
- [ ] T047 [US6] Implement `searchCustomers`, `fetchKanbanOrders`, `updateOrderStatus`, `recordPayment`, `cloneOrder`, `markOriginOrdersPrinted`, `listServices/upsertService`, and `listPresets/upsertPreset` in `Sources/PrintCraftShop/Repositories/GRDBShopRepository.swift`
- [ ] T048 [P] [US6] Implement `OpenSourceMacOS3DModelCatalog`, `GeminiCreativeSeam` (type contracts for Google One AI Pro `agy` + Keychain Gemini API Key + print-friendly style presets), `Form3DParityProtocols`, and `Environment3DProbe` (read-only Phase 2/3 seam verifying `uv`, Xcode C++, and optional `agy` path without starting AI Creative, 3D generation, or part splitting) per [Future3DSeamContract.md](../contracts/Future3DSeamContract.md) in `Sources/PrintCraft3DBridge/`
- [ ] T049 [US6] Build Shop Ops views (`KanbanBoardView`, `CustomerCRMView`, `PricingConfigView`, `PresetManagerView`, `StorageBackupSettingsView` with Appearance Light/Dark/System & VI/EN Language selector), `UnifiedModelHubView` (2D `SeedVR2`/CoreML + Phase 2 3D catalog), and honest `Studio3DPreviewView` (Phase 2 Gemini Creative & full `form3d` parity + Phase 3 Manifold roadmap cards) in `Sources/PrintCraftApp/`

**Checkpoint**: User Story 6 hoàn chỉnh — toàn bộ vòng đời tiệm in ảnh thương mại & nền tảng hợp nhất Giai đoạn 1 sẵn sàng vận hành.

---

## Phase 9: Polish, E2E Validation & Packaging

**Purpose**: Kiểm chứng hiệu năng thực tế trên MacBook Pro M4 Pro, bảo mật, hoàn thiện Onboarding và đóng gói `.app` / `.dmg`

- [ ] T050 [P] Run full `quickstart.md` validation scenarios (1,000-photo benchmark, multi-size 76–91% utilization, custom paper/frame + optimal hand-cut guides, 3x4 1:1 mm print verification, SeedVR2 LAB comparison, Light/Dark white-paper check, live VI/EN switch, thermal throttle test, backup/purge) and record metrics
- [ ] T051 [P] Security & privacy audit: verify zero `CORS *`, strict `^ord_`/`^proj_` path boundaries, zero original-file mutation, no browser cookie scraping, Keychain-only secret policy, `agy` non-HTTP configuration, and SHA-256 verification across `Sources/`
- [ ] T052 Create `Scripts/package_dmg.sh` to build `arm64` Release `.app` bundle (with embedded Core ML baseline weights, 50 frames, hardened runtime entitlements) and signed/local `.dmg`
- [ ] T053 Update Graphify knowledge graph (`/Users/nguyenducvuong/.local/bin/graphify update .`) after source implementation commits

---

## Dependencies & Execution Order

### Phase Dependencies

- **Phase 1 (Setup)**: Bắt đầu ngay.
- **Phase 2 (Foundational)**: Phụ thuộc Phase 1 — **CHẶN toàn bộ US1–US6**.
- **Phase 3 (US1 — 4-Step Flow & 1:1 Canvas)**: Phụ thuộc Phase 2.
- **Phase 4 (US2 — 6 Layout Modes & 1,000-Photo Batch)**: Phụ thuộc Phase 2 (tích hợp UI với US1 ở T024).
- **Phase 5 (US3 — 300 DPI PDF, 1:1 Direct Print & ICC)**: Phụ thuộc Phase 2 & giao diện dữ liệu `LayoutResult` của US2.
- **Phase 6 (US4 — Specialized Templates & 50 Seasonal Frames)**: Phụ thuộc Phase 2 & `GridSolver` của US2.
- **Phase 7 (US5 — Non-destructive Edit, PDF Extract & SeedVR2 AI)**: Phụ thuộc Phase 2 & pipeline render ảnh của US3.
- **Phase 8 (US6 — Kanban, CRM, Pricing, Backup & 3D Seam)**: Phụ thuộc Phase 2; nối với màn tạo đơn của US1.
- **Phase 9 (Polish & Packaging)**: Phụ thuộc toàn bộ US1–US6.

### Parallel Opportunities

- Trong **Phase 2**: `T004/T005/T006/T007` (Core), `T009/T010` (Shop DB), và `T011/T012` (Model Hub) chạy song song sau khi có `Package.swift`.
- Sau **Phase 2**: Nhóm Engine (`T019–T023` US2, `T025–T029` US3, `T031–T033` US4) có thể chạy song song với nhóm Shop Ops (`T042–T047` US6) và nhóm AI Upscaler (`T035–T039` US5).

```bash
# Parallel Example after Phase 2 completes:
# Stream A: PrintCraft2DEngine (GridSolver + MultiSizeMaxRectsSolver + StreamingPdfExporter)
# Stream B: PrintCraftShop (TieredPricingCalculator + GRDBShopRepository + SQLiteBackupService)
# Stream C: PrintCraftAI (FastBatchCoreMLUpscaler + SeedVR2MLXUpscaler + LabColorMatcher)
```

---

## Implementation Strategy

### MVP First (P1 Core: Phases 1–5)
1. Hoàn tất Phase 1 + Phase 2 (nền tảng Core + DB + MemoryArbiter).
2. Hoàn tất US1 + US2 + US3 → **STOP and VALIDATE**: Đã có một phần mềm quầy in ảnh chạy thật hoàn chỉnh (nhận đơn, dàn 1.000 ảnh, dồn nhiều khổ, xuất PDF 300 DPI, in thẳng 1:1, căn lề, ICC).

### Full Phase 1 Release (Phases 6–9)
3. Bổ sung US4 (Ảnh thẻ 3x4, Polaroid, Photobooth, 50 khung mùa vụ), US5 (Chỉnh ảnh + AI SeedVR2 + trích xuất PDF), và US6 (Kanban, CRM, bảng giá bậc thang, Preset, sao lưu/dọn rác, Model Hub + seam Phase 2/3).
4. Chạy `quickstart.md`, kiểm toán bảo mật và đóng gói `.dmg` cho MacBook Pro M4 Pro.
