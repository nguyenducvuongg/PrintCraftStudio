# PrintCraft Studio — Phase 1 (2D Photo Print Studio & Shop Ops Core) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Xây dựng hoàn chỉnh ứng dụng macOS bản địa **PrintCraft Studio** Giai đoạn 1 gồm **Shop Ops Core** (SQLite WAL+FTS5 Zero-BLOB CRM, Kanban 4 cột, bảng giá bậc thang, Preset, sao lưu/dọn rác, Model Hub, **Apple HIG Light/Dark Mode giữ nền giấy trắng + Tiếng Việt mặc định ưu tiên/Tiếng Anh**, giám sát nhiệt/pin MacBook) và trọn vẹn **2D Photo Print Studio** (dàn 1.000 ảnh 6×9 cm → 112 tờ A4 trong `<= 2 phút`, Multi-size 76–91% với tối ưu cắt tay, **khổ ảnh & khổ giấy tùy biến + 4 kiểu đường cắt tối ưu cắt tay & nhãn lề**, Ảnh thẻ 3×4, Polaroid Mini 54×86 & 6×9, Photobooth, 50 khung mùa vụ, chỉnh ảnh không phá hủy, PDF vector thiệp mời, cảnh báo mờ `< 200 DPI`, làm nét AI 2 mức gồm `SeedVR2`, xuất PDF 300 DPI `sRGB/CMYK`, căn lề 4 cạnh & in trực tiếp 1:1).

**Architecture:** Một Swift Package đa module (`PrintCraftCore`, `PrintCraftShop`, `PrintCraft2DEngine`, `PrintCraftAI`, `PrintCraft3DBridge`, `PrintCraftApp`) chạy thuần Swift 6.4+ (`SwiftUI` + `AppKit` + `CoreImage` Metal + `ColorSync` + `PDFKit` + `NSPrintOperation` + `GRDB.swift` + `CoreML` + `MLX-Swift`). Các phân hệ Giai đoạn 2 (Gemini Creative Studio kết nối Google One AI Pro/`agy` + Keychain API Key, kế thừa 100% quy trình 5-step/4-step `form3d` qua Python `uv` AI 3D Worker) và Giai đoạn 3 (C++20 `Manifold` tách part/khớp/chốt làm sau cùng) chỉ tích hợp seam hợp đồng và danh mục Model Hub trung thực trong Giai đoạn 1. Lộ trình 4 giai đoạn xem tại [docs/ROADMAP.md](file:///Users/nguyenducvuong/Documents/2-3D_printer_project/docs/ROADMAP.md).

**Tech Stack:** macOS 15.0+ (`arm64`), Swift 6.4.2 (`swift-tools-version: 6.0`), `GRDB.swift` (SQLite WAL + FTS5), `MLX-Swift` (`SeedVR2-3B-mlx-int8` / `3B-fp16` / `7B-q4`), Apple `CoreML`, `CoreImage` (Metal), `ColorSync`, `PDFKit`, `NSPrintOperation`, `ImageIO`, `CryptoKit`, `Swift Testing` (`import Testing`).

**Spec:** [docs/superpowers/specs/2026-12-05-printcraft-studio-design.md](file:///Users/nguyenducvuong/Documents/2-3D_printer_project/docs/superpowers/specs/2026-12-05-printcraft-studio-design.md) & [specs/001-unified-studio-2d-mvp/spec.md](file:///Users/nguyenducvuong/Documents/2-3D_printer_project/specs/001-unified-studio-2d-mvp/spec.md)

---

## Global Constraints

- **Platform & Hardware Floor**: macOS 15.0+ Apple Silicon (`arm64`), tối ưu cho **MacBook Pro M4 Pro (24 GB Unified Memory, 460 GB SSD)**.
- **Memory & Streaming Bounds**: Xuất PDF lô **1.000 ảnh 60×90 mm → 112 tờ A4** phải hoàn tất `<= 120 giây` với đỉnh RSS `< 600 MB` (sử dụng `CGImageSourceCreateThumbnailAtIndex` + `autoreleasepool` từng trang).
- **AI Memory Arbiter & MacBook Thermal Discipline**: Tối đa **01 mô hình AI nặng** trên Unified Memory tại một thời điểm (`maxSafeAiBudgetGb = 17.5 GB` trên máy 24 GB); `SeedVR2-7B` bắt buộc bật `enableVaeTiling = true` và LAB color preservation; `MacBookResourceMonitor` giảm tải nền khi `thermalState >= .serious`, áp lực bộ nhớ hoặc `isLowPowerModeEnabled`.
- **Zero-BLOB Database & Bookmarks**: SQLite (`~/Library/Application Support/PrintCraftStudio/db/studio.sqlite`) tuyệt đối không lưu binary ảnh/PDF/mesh; ảnh khách hàng 2D mặc định lưu **macOS Security-Scoped Bookmarks** kèm thumbnail `~20 KB` ở `~/Library/Caches/PrintCraftStudio/thumbnails/`.
- **Physical Print Fidelity**: `1 mm = 72.0 / 25.4 pt`, sai số kích thước hình học `<= 0.1 mm`; tràn lề kẹp ở `effectiveBleedMm = min(bleedMarginMm, gapBetweenPhotosMm / 2.0)`; in thẳng khóa `NSPrintInfo.scalingFactor = 1.0`; bù lề 4 cạnh bằng tịnh tiến cứng `shiftXMm = (offsetRightMm - offsetLeftMm) / 2.0`, `shiftYMm = (offsetTopMm - offsetBottomMm) / 2.0` không co giãn.
- **Security Rules**: Không mở `CORS *`, không API nhận binary path tùy ý, regex whitelist `^ord_[a-zA-Z0-9_-]{8,40}$` / `^proj_[0-9]{4}$` kiểm tra ranh giới đường dẫn, bắt buộc kiểm tra **SHA-256** mọi mô hình tải về, 0% ghi đè tệp ảnh gốc khách hàng.

---

## Review Focus

1. **Giới hạn RAM & Thời gian Xuất PDF Lô 1.000 Ảnh**: Giải mã ảnh 48 MP bằng `CGImage` đầy đủ sẽ gây tràn RAM; `StreamingPdfExporter` phải downscale qua `CGImageSourceCreateThumbnailAtIndex` ở đúng pixel 300 DPI bên trong `autoreleasepool` — được khóa cứng bởi `StreamingPdfBenchmarkTests.export1000Photos6x9StaysUnderMemoryAndTimeBudget`.
2. **Bookmark Ảnh Gốc Bị Ngắt Kết Nối / Hỏng Tệp**: USB/thư mục khách bị rút ra hoặc có 1 file corrupt không được làm sập đơn 1.000 ảnh hay xuất ô trắng âm thầm — được khóa cứng bởi `BookmarkRelinkTests.corruptOrMissingSourceReportsRecoverableIssue`.
3. **Độ Chính Xác 1:1 mm, Tràn Lề Cạnh Nhau & Bù Lề 4 Cạnh Không Co Cỡ**: Lỗi nhân đôi dịch chuyển hoặc scale lệch làm sai cỡ ảnh thẻ 3×4 (`30.0 × 40.0 mm`); `bleed` không được đè lên ảnh kế bên — được khóa cứng bởi `PdfAccuracyAndCalibrationTests` (`MediaBox/TrimBox <= 0.1 mm`, `effectiveBleed`, `rigidShift`).
4. **Dồn Khổ `Multi-Size` Quá Khổ Giấy, Xoay 90° (`10/10x15` & `10/A4`), và Lượt `Batch` Không Tính Tiền Trùng**: Item lớn hơn vùng in không được lặp vô hạn; lượt in `batch` phải giữ `totalAmountVnd == 0` không cộng vào công nợ khách — được khóa cứng bởi `MultiSizeAndBatchTests.oversizeThrowsCleanError` & `TieredPricingTests.batchRunIsNonBillable`.
5. **Tranh Chấp Bộ Nhớ `MemoryArbiter` & Lệch Màu `SeedVR2`**: Nạp model thứ hai phải tự xả model rỗi trước và xóa cache GPU; hủy ngang `Task` phải giải phóng slot; `SeedVR2` phải giữ nguyên màu trung bình LAB — được khóa cứng bởi `MemoryArbiterTests.secondHeavyModelEvictsIdleSlot` & `UpscalerAndPdfExtractTests.labColorPreservationMatchesSource`.
6. **Đường Cắt Tay Tối Ưu, Khổ Tùy Biến & Màu Giấy Trắng Trong Dark Mode**: Đường cắt thẳng xuyên mép (`fullThroughLines`) không bao giờ vẽ đè lên ruột ảnh; `sharedCutLines` khi `gap == 0` không vẽ trùng nét; vạch ngoài lề giữ đủ dấu cắt sau nhát cắt đầu; tờ giấy xem trước `Canvas1to1View` luôn giữ sắc trắng `#FFFFFF` khi chuyển Dark Mode và ngôn ngữ khởi động ưu tiên Tiếng Việt — được khóa cứng bởi `GridAndBasicLayoutTests.customPaperAndOptimalHandCutLinesAvoidPhotoInteriors` & `LocalizationAndAppearanceTests.vietnameseDefaultAndWhitePaperSurfaceAcrossThemes`.

---

## File Structure

```text
Package.swift
.swiftlint.yml
Sources/
├── PrintCraftCore/
│   ├── Models/
│   │   ├── ShopEnums.swift
│   │   ├── Customer.swift
│   │   ├── PrintOrder.swift
│   │   ├── OrderPhotoItem.swift
│   │   ├── ShopCatalogEntities.swift     # ServiceItem, OrderAddonItem, PrintPreset, PrinterConfiguration, PrintTemplate
│   │   ├── AIAnd3DEntities.swift         # InstalledAIModel, Order3DMetadata
│   │   └── AppPreferences.swift          # AppearanceMode (Light/Dark/System), AppLanguage (vi default/en), GeminiConnectorMode, CloudPrivacyConsent
│   ├── Storage/
│   │   ├── IDValidator.swift
│   │   ├── StoragePaths.swift
│   │   ├── SecurityScopedBookmarkService.swift
│   │   └── APFSCoWHelper.swift
│   └── Memory/
│       ├── MemoryArbiter.swift
│       └── MacBookResourceMonitor.swift  # ProcessInfo.thermalState, MemoryPressure, LowPowerMode throttle
├── PrintCraftShop/
│   ├── Database/
│   │   ├── AppDatabase.swift
│   │   └── SeedDataProvider.swift
│   ├── Pricing/
│   │   └── TieredPricingCalculator.swift
│   ├── Maintenance/
│   │   ├── SQLiteBackupService.swift
│   │   └── DeliveredOrderPurgeService.swift
│   └── Repositories/
│       └── GRDBShopRepository.swift
├── PrintCraft2DEngine/
│   ├── Geometry/
│   │   ├── GeometryTypes.swift
│   │   └── CutMarksGenerator.swift
│   ├── Layout/
│   │   ├── BasicLayoutSolvers.swift
│   │   ├── MultiSizeMaxRectsSolver.swift
│   │   └── SpecializedTemplateSolver.swift
│   ├── Imaging/
│   │   ├── OrderIntakeService.swift
│   │   ├── DpiAnalyzer.swift
│   │   ├── CoreImageAdjustmentPipeline.swift
│   │   ├── ColorSyncSoftProofing.swift
│   │   └── PdfPageExtractor.swift
│   ├── Printing/
│   │   ├── CalibrationTestSheetGenerator.swift
│   │   ├── StreamingPdfExporter.swift
│   │   └── DirectPrintManager.swift
│   └── Resources/SeasonalFrames/
│       └── SeasonalFrameBundle.swift
├── PrintCraftAI/
│   ├── ModelHub/
│   │   ├── ModelCatalog.swift
│   │   └── Sha256VerifiedDownloader.swift
│   └── Upscalers/
│       ├── LabColorMatcher.swift
│       ├── FastBatchCoreMLUpscaler.swift
│       └── SeedVR2MLXUpscaler.swift
├── PrintCraft3DBridge/
│   ├── Contracts/
│   │   ├── Seam3DProtocols.swift
│   │   └── GeminiCreativeSeam.swift      # GeminiConnectorMode (agy Google One AI Pro / Keychain API Key) & PrintStylePreset
│   └── Catalog/OpenSourceMacOS3DModelCatalog.swift
└── PrintCraftApp/
    ├── App/
    │   ├── PrintCraftStudioApp.swift
    │   └── NavigationShellView.swift
    ├── Resources/
    │   └── Localizable.xcstrings         # Vietnamese (default priority) & English strings
    ├── PhotoStudio2D/
    │   ├── PhotoWorkspaceView.swift
    │   ├── Canvas1to1View.swift
    │   ├── LayoutConfigSidebarView.swift
    │   ├── TemplateGalleryView.swift
    │   ├── CropPanOverlayView.swift
    │   ├── ColorAdjustmentPanelView.swift
    │   └── AIUpscaleCompareView.swift
    ├── ShopOps/
    │   ├── KanbanBoardView.swift
    │   ├── CustomerCRMView.swift
    │   ├── PricingConfigView.swift
    │   └── StorageBackupSettingsView.swift
    ├── Printers/
    │   └── PrinterCalibrationView.swift
    ├── ModelHubUI/
    │   └── UnifiedModelHubView.swift
    └── Studio3DPreview/
        └── Studio3DPreviewView.swift
Tests/
├── PrintCraftCoreTests/
├── PrintCraftShopTests/
├── PrintCraft2DEngineTests/
├── PrintCraftAITests/
└── PrintCraft3DBridgeTests/
Scripts/
└── package_dmg.sh
```

---

### Task 1: SwiftPM Multi-Module Package & Linting Setup

**Files:**
- Create: `Package.swift`
- Create: `.swiftlint.yml`
- Create: placeholder `Sources/<Target>/<Target>.swift` and `Tests/<Target>Tests/SmokeTests.swift`

**Interfaces:**
- Produces: 6 SwiftPM targets (`PrintCraftCore`, `PrintCraftShop`, `PrintCraft2DEngine`, `PrintCraftAI`, `PrintCraft3DBridge`, `PrintCraftApp`) và 5 test targets tương ứng với nền tảng `.macOS(.v15)` + `swiftLanguageModes: [.v6]`.

- [ ] **Step 1: Write the failing smoke test & package check**

```swift
import Testing
@testable import PrintCraftCore

@Test func packageTargetsResolve() {
    #expect(PrintCraftCoreVersion.identifier == "com.printcraft.studio.core")
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `swift test --filter packageTargetsResolve`  
Expected: FAIL (`Package.swift` chưa tồn tại).

- [ ] **Step 3: Create `Package.swift`, `.swiftlint.yml`, and target placeholders**

Khai báo `GRDB.swift` (`>= 7.0.0`) cho `PrintCraftShop` và `mlx-swift` (`>= 0.21.0`) cho `PrintCraftAI` trong `Package.swift` với `swift-tools-version: 6.0`, platform `.macOS(.v15)`, các target dependencies đúng theo sơ đồ kiến trúc.

- [ ] **Step 4: Run `swift package resolve` and `swift test`**

Run: `swift test --filter packageTargetsResolve`  
Expected: PASS (`packageTargetsResolve` xanh).

- [ ] **Step 5: Commit**

```bash
git add Package.swift .swiftlint.yml Sources Tests
git commit -m "chore: scaffold PrintCraft Studio Swift 6 multi-target package"
```

---

### Task 2: Domain Models, Enums, `AppPreferences` & Canonical Field Validation (`PrintCraftCore`)

**Files:**
- Create: `Sources/PrintCraftCore/Models/ShopEnums.swift`
- Create: `Sources/PrintCraftCore/Models/Customer.swift`
- Create: `Sources/PrintCraftCore/Models/PrintOrder.swift`
- Create: `Sources/PrintCraftCore/Models/OrderPhotoItem.swift`
- Create: `Sources/PrintCraftCore/Models/ShopCatalogEntities.swift`
- Create: `Sources/PrintCraftCore/Models/AIAnd3DEntities.swift`
- Create: `Sources/PrintCraftCore/Models/AppPreferences.swift`
- Test: `Tests/PrintCraftCoreTests/DomainModelsValidationTests.swift`

**Interfaces:**
- Produces: `Sendable`, `Codable`, `Equatable`, `Identifiable` structs & enums matching `specs/001-unified-studio-2d-mvp/data-model.md` (`Customer`, `PrintOrder`, `OrderPhotoItem`, `OrderAddonItem`, `ServiceItem`, `PrintPreset`, `PrinterConfiguration`, `PrintTemplate`, `InstalledAIModel`, `Order3DMetadata`, `AppPreferences`, `OrderStatus`, `PaymentStatus`, `OrderKind`, `LayoutMode`, `PaperSize`, `CutLineStyle`, `CutLineContrastMode`, `AppearanceMode`, `AppLanguage`, `GeminiConnectorMode`, `PrintColorSpace`, `PricingUnit`, `BorderStyle`, `ColorPresetName`, `AIEnhancementModelKind`, `AIModelRuntime`, `AIModelInstallStatus`).

- [ ] **Step 1: Write the failing test**

```swift
import Testing
@testable import PrintCraftCore

@Test func orderPhotoItemComputesBlurFlagBelow200Dpi() {
    let dpi = OrderPhotoItem.computeEffectiveDpi(pixelWidth: 600, pixelHeight: 800, photoWidthMm: 100, photoHeightMm: 150, cropZoom: 1.0)
    #expect(dpi < 200.0)
    #expect(OrderPhotoItem.isBlurry(dpi: dpi) == true)
}

@Test func printerCalibrationRigidTranslationPreservesCenterAnd1to1Scale() {
    let config = PrinterConfiguration(
        id: "printer_1", printerName: "Epson L8050", driverName: "EPSON_L8050",
        iccProfileRelPath: nil, outputColorSpace: .srgb,
        offsetTopMm: 1.0, offsetBottomMm: -1.0, offsetLeftMm: 2.0, offsetRightMm: 0.0,
        defaultResolutionDpi: 300, supportedPaperSizes: [.a4, .p10x15]
    )
    let shift = config.rigidCenteringShiftMm()
    #expect(abs(shift.dxMm - (-1.0)) < 0.001)
    #expect(abs(shift.dyMm - 1.0) < 0.001)
}

@Test func appPreferencesDefaultToVietnameseAndPrivacyProtectedLocalFirst() {
    let prefs = AppPreferences.defaultPreferences
    #expect(prefs.language == .vietnamese)
    #expect(prefs.appearanceMode == .system)
    #expect(prefs.respectLowPowerMode == true)
    #expect(prefs.geminiConnectorMode == .disabled)
    #expect(prefs.cloudPrivacyConsentRequired == true)
    let order = PrintOrder.fixture()
    #expect(order.cutLineStyle == .marginTicks)
    #expect(order.manualCutOptimization == true)
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `swift test --filter DomainModelsValidationTests`  
Expected: FAIL (`OrderPhotoItem`, `PrinterConfiguration` chưa định nghĩa).

- [ ] **Step 3: Implement domain models and `rigidCenteringShiftMm()` / `computeEffectiveDpi(...)`**

Implement tất cả entity, validation `init` bounds (kẹp `-25...25 mm`, `cropZoom 1...10`, `unpaidAmountVnd = max(0, total - paid)`, `isInternalBatchRun` tự ép `customerId = nil`, `totalAmountVnd = 0`).

- [ ] **Step 4: Run test to verify it passes**

Run: `swift test --filter DomainModelsValidationTests`  
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/PrintCraftCore/Models Tests/PrintCraftCoreTests/DomainModelsValidationTests.swift
git commit -m "feat(core): add canonical domain entities and calibration/DPI math"
```

---

### Task 3: Security ID Validation, StoragePaths, Bookmarks & APFS CoW (`PrintCraftCore`)

**Files:**
- Create: `Sources/PrintCraftCore/Storage/IDValidator.swift`
- Create: `Sources/PrintCraftCore/Storage/StoragePaths.swift`
- Create: `Sources/PrintCraftCore/Storage/SecurityScopedBookmarkService.swift`
- Create: `Sources/PrintCraftCore/Storage/APFSCoWHelper.swift`
- Test: `Tests/PrintCraftCoreTests/StorageAndSecurityTests.swift`
- Test: `Tests/PrintCraftCoreTests/BookmarkRelinkTests.swift`

**Interfaces:**
- Produces:
  - `IDValidator.validateOrderID(_ id: String) throws -> String` (`^ord_[a-zA-Z0-9_-]{8,40}$`)
  - `IDValidator.validateProjectID(_ id: String) throws -> String` (`^proj_[0-9]{4}$`)
  - `IDValidator.safeChildURL(parent: URL, childName: String) throws -> URL`
  - `StoragePaths` (`dbFileURL`, `backupsDir`, `profilesDir`, `orders2DDir`, `models3DDir`, `modelsDir`, `thumbnailsCacheDir`, `tempRendersDir`, `aiTempDir`, configurable external root)
  - `SecurityScopedBookmarkService` (`createBookmark(for:)`, `resolveBookmark(_:) -> ResolvedBookmark`, graceful error on missing target)
  - `APFSCoWHelper.cloneItem(at src: URL, to dst: URL) throws` (using `Darwin.clonefile` with copy fallback)

- [ ] **Step 1: Write the failing tests (including Review Focus #2)**

```swift
import Foundation
import Testing
@testable import PrintCraftCore

@Test func idValidatorBlocksPathTraversal() {
    #expect(throws: StorageSecurityError.self) { try IDValidator.validateOrderID("../etc/passwd") }
    #expect(throws: StorageSecurityError.self) { try IDValidator.validateOrderID("ord_../../bad") }
    #expect(throws: StorageSecurityError.self) { try IDValidator.validateProjectID("project_12") }
    #expect((try? IDValidator.validateOrderID("ord_20261205_001")) == "ord_20261205_001")
    #expect((try? IDValidator.validateProjectID("proj_0001")) == "proj_0001")
}

@Test func corruptOrMissingSourceReportsRecoverableIssue() throws {
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let file = tmp.appendingPathComponent("missing.jpg")
    try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    try Data("test".utf8).write(to: file)
    let bookmark = try SecurityScopedBookmarkService.createBookmark(for: file)
    try FileManager.default.removeItem(at: file)
    #expect(throws: BookmarkResolutionError.sourceFileMissing) {
        _ = try SecurityScopedBookmarkService.resolveBookmark(bookmark)
    }
    try? FileManager.default.removeItem(at: tmp)
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `swift test --filter "StorageAndSecurityTests|BookmarkRelinkTests"`  
Expected: FAIL (`IDValidator`, `SecurityScopedBookmarkService` chưa tồn tại).

- [ ] **Step 3: Implement `IDValidator`, `StoragePaths`, `SecurityScopedBookmarkService`, and `APFSCoWHelper`**

Dùng `.standardizedFileURL` xác minh tiền tố thư mục cha trong `safeChildURL`; dùng `URL.bookmarkData(options: .withSecurityScope)` và fallback graceful khi chạy trong test CLI không có app sandbox.

- [ ] **Step 4: Run tests to verify they pass**

Run: `swift test --filter "StorageAndSecurityTests|BookmarkRelinkTests"`  
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/PrintCraftCore/Storage Tests/PrintCraftCoreTests
git commit -m "feat(core): add ID path-traversal guard, storage paths, bookmarks, and APFS clone"
```

---

### Task 4: `MemoryArbiter` & `MacBookResourceMonitor` for 24 GB Unified Memory (`PrintCraftCore`)

**Files:**
- Create: `Sources/PrintCraftCore/Memory/MemoryArbiter.swift`
- Create: `Sources/PrintCraftCore/Memory/MacBookResourceMonitor.swift`
- Test: `Tests/PrintCraftCoreTests/MemoryArbiterTests.swift`

**Interfaces:**
- Produces:
  - `public actor MemoryArbiter` with `acquireSlot(for: InstalledAIModel, unloadHandler: @escaping @Sendable () async -> Void) async throws -> AIModelLease`
  - `releaseSlot(_ lease: AIModelLease) async`
  - `unloadAllIdleModels() async`
  - `public actor MacBookResourceMonitor` (`recommendedMaxConcurrentExports(thermalState:lowPowerModeEnabled:memoryPressure:)`).

- [ ] **Step 1: Write the failing test (Review Focus #5)**

```swift
import Foundation
import Testing
@testable import PrintCraftCore

@Test func secondHeavyModelEvictsIdleSlotAndEnforcesBudget() async throws {
    actor UnloadTracker {
        var unloaded: [String] = []
        func mark(_ id: String) { unloaded.append(id) }
    }
    let tracker = UnloadTracker()
    let arbiter = MemoryArbiter(systemPhysicalMemoryGb: 24.0, maxSafeAiBudgetGb: 17.5)
    let seedVR2 = InstalledAIModel.fixture(id: "seedvr2-3b-mlx-int8", peakRamGb: 8.5, requiresTiling: false)
    let hunyuan = InstalledAIModel.fixture(id: "hunyuan3d-2mv-turbo", peakRamGb: 14.0, requiresTiling: false)
    let tooLarge = InstalledAIModel.fixture(id: "huge-20gb", peakRamGb: 20.0, requiresTiling: false)

    let lease1 = try await arbiter.acquireSlot(for: seedVR2) { await tracker.mark(seedVR2.modelId) }
    await arbiter.releaseSlot(lease1)

    let lease2 = try await arbiter.acquireSlot(for: hunyuan) {}
    #expect(await tracker.unloaded == ["seedvr2-3b-mlx-int8"])
    await arbiter.releaseSlot(lease2)

    await #expect(throws: AIResourceError.exceedsSafeMemoryBudget) {
        _ = try await arbiter.acquireSlot(for: tooLarge) {}
    }

    let throttled = MacBookResourceMonitor.recommendedBackgroundConcurrency(
        thermalState: .serious, lowPowerModeEnabled: true, memoryPressureWarning: false
    )
    #expect(throttled == 1)
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `swift test --filter MemoryArbiterTests`  
Expected: FAIL (`MemoryArbiter` chưa tồn tại).

- [ ] **Step 3: Implement `MemoryArbiter` actor**

Thực thi logic độc quyền 1 model nặng (`estimatedPeakRamGb >= 2.0`), từ chối khi vượt `maxSafeAiBudgetGb`, báo `AIResourceError.modelBusy` khi model đang chạy chưa nhả lease, và hỗ trợ `unloadAllIdleModels()` theo timer 60s.

- [ ] **Step 4: Run test to verify it passes**

Run: `swift test --filter MemoryArbiterTests`  
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/PrintCraftCore/Memory/MemoryArbiter.swift Tests/PrintCraftCoreTests/MemoryArbiterTests.swift
git commit -m "feat(core): add MemoryArbiter actor protecting 24 GB Unified Memory"
```

---

### Task 5: GRDB SQLite WAL + FTS5 Schema, Migrations & Seed Catalog (`PrintCraftShop`)

**Files:**
- Create: `Sources/PrintCraftShop/Database/AppDatabase.swift`
- Create: `Sources/PrintCraftShop/Database/SeedDataProvider.swift`
- Test: `Tests/PrintCraftShopTests/DatabaseMigrationTests.swift`

**Interfaces:**
- Produces: `public final class AppDatabase: Sendable` (`init(path:) throws`, `.inMemory()`, `dbWriter: any DatabaseWriter`, 10 canonical tables + `customers_fts` + triggers + seed data for 5 services, 4 presets, 50 Christmas/seasonal templates + 3 specialized templates + model catalog).

- [ ] **Step 1: Write the failing test**

```swift
import Testing
@testable import PrintCraftShop
@testable import PrintCraftCore

@Test func migrationsAndSeedDataPopulate5Services4PresetsAnd50SeasonalFrames() async throws {
    let db = try AppDatabase.inMemory()
    let counts = try await db.dbWriter.read { d in
        let svc = try Int.fetchOne(d, sql: "SELECT COUNT(*) FROM service_items") ?? 0
        let preset = try Int.fetchOne(d, sql: "SELECT COUNT(*) FROM print_presets") ?? 0
        let seasonal = try Int.fetchOne(d, sql: "SELECT COUNT(*) FROM print_templates WHERE category = 'seasonal'") ?? 0
        let flagship = try String.fetchAll(d, sql: "SELECT template_name FROM print_templates WHERE season_type = 'christmas'")
        return (svc, preset, seasonal, flagship)
    }
    #expect(counts.0 >= 5)
    #expect(counts.1 >= 4)
    #expect(counts.2 == 50)
    #expect(counts.3.contains("Trắng tuyết xanh băng"))
    #expect(counts.3.contains("Linen hộp quà kraft"))
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `swift test --filter DatabaseMigrationTests`  
Expected: FAIL (`AppDatabase` chưa tồn tại).

- [ ] **Step 3: Implement `AppDatabase` (`GRDB` WAL + FTS5) & `SeedDataProvider`**

Cấu hình `PRAGMA journal_mode = WAL; PRAGMA foreign_keys = ON;`, tạo đủ 10 bảng + `customers_fts` (sync triggers), và seed 5 dịch vụ, 4 preset, 50 khung Giáng sinh/lễ hội (đủ 8 mẫu chủ đạo từ đặc tả), 3 mẫu chuyên biệt (`3x4`, `Polaroid Mini`, `Photobooth`).

- [ ] **Step 4: Run test to verify it passes**

Run: `swift test --filter DatabaseMigrationTests`  
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/PrintCraftShop/Database Tests/PrintCraftShopTests/DatabaseMigrationTests.swift
git commit -m "feat(shop): add GRDB WAL+FTS5 schema migrations and initial shop seed catalog"
```

---

### Task 6: `TieredPricingCalculator` & `ReceiptFormatter` (`PrintCraftShop`)

**Files:**
- Create: `Sources/PrintCraftShop/Pricing/TieredPricingCalculator.swift`
- Test: `Tests/PrintCraftShopTests/TieredPricingTests.swift`

**Interfaces:**
- Consumes: `PrintOrder`, `OrderPhotoItem`, `OrderAddonItem`, `ServiceItem`, `Order3DMetadata`
- Produces: `TieredPricingCalculator.calculate(order:items:addons:servicesById:) -> OrderPricingBreakdown` and `ReceiptFormatter.formatText(order:breakdown:customer:) -> String`.

- [ ] **Step 1: Write the failing test (including Review Focus #4 `batchRunIsNonBillable`)**

```swift
import Testing
@testable import PrintCraftShop
@testable import PrintCraftCore

@Test func tieredPricingSwitchesAt50PhotosAndCalculatesAddons() {
    let svc10x15 = ServiceItem.seedPhoto10x15() // 3000, threshold 50 -> 2500
    let svcPlastic = ServiceItem.seedEpPlastic() // 2000 addon
    let services = [svc10x15.id: svc10x15, svcPlastic.id: svcPlastic]

    let b49 = TieredPricingCalculator.calculate(
        order: .fixture(primaryServiceId: svc10x15.id),
        items: [.fixture(quantity: 49, serviceItemId: svc10x15.id)],
        addons: [], servicesById: services
    )
    #expect(b49.totalAmountVnd == 147_000)

    let b55 = TieredPricingCalculator.calculate(
        order: .fixture(primaryServiceId: svc10x15.id),
        items: [
            .fixture(quantity: 55, serviceItemId: svc10x15.id),
            .fixture(quantity: 1, serviceItemId: svc10x15.id, isGiftBonusSlot: true),
        ],
        addons: [.fixture(serviceItemId: svcPlastic.id, quantity: 55, unitPrice: 2000)],
        servicesById: services
    )
    #expect(b55.totalAmountVnd == 247_500) // 55*2500 + 55*2000 (gift slot is free)
}

@Test func batchRunIsNonBillable() {
    let order = PrintOrder.fixture(layoutMode: .batch, isInternalBatchRun: true)
    let breakdown = TieredPricingCalculator.calculate(order: order, items: [.fixture(quantity: 12)], addons: [], servicesById: [:])
    #expect(breakdown.totalAmountVnd == 0)
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `swift test --filter TieredPricingTests`  
Expected: FAIL (`TieredPricingCalculator` chưa tồn tại).

- [ ] **Step 3: Implement `TieredPricingCalculator` & `ReceiptFormatter`**

Gom nhóm theo `item.serviceItemId ?? order.primaryServiceId`, bỏ qua `isGiftBonusSlot`, tính bậc thang/theo bộ/3D seam (`perHeightMm`/`perVolumeCm3`), trả `0` nếu `isInternalBatchRun`.

- [ ] **Step 4: Run test to verify it passes**

Run: `swift test --filter TieredPricingTests`  
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/PrintCraftShop/Pricing Tests/PrintCraftShopTests/TieredPricingTests.swift
git commit -m "feat(shop): add TieredPricingCalculator supporting multi-size, addons, and non-billable batch"
```

---

### Task 7: `GRDBShopRepository`, Backup & Auto-Purge (`PrintCraftShop`)

**Files:**
- Create: `Sources/PrintCraftShop/Repositories/GRDBShopRepository.swift`
- Create: `Sources/PrintCraftShop/Maintenance/SQLiteBackupService.swift`
- Create: `Sources/PrintCraftShop/Maintenance/DeliveredOrderPurgeService.swift`
- Test: `Tests/PrintCraftShopTests/OrderIngestionAndReorderTests.swift`
- Test: `Tests/PrintCraftShopTests/CRMAndMaintenanceTests.swift`

**Interfaces:**
- Consumes: `AppDatabase`, `TieredPricingCalculator`, `IDValidator`, `StoragePaths`
- Produces: `GRDBShopRepository: ShopRepositoryProtocol`, `SQLiteBackupService`, `DeliveredOrderPurgeService`.

- [ ] **Step 1: Write the failing tests**

```swift
import Foundation
import Testing
@testable import PrintCraftShop
@testable import PrintCraftCore

@Test func fts5CustomerSearchUnder100MsOn2000Customers() async throws {
    let db = try AppDatabase.inMemory()
    let repo = GRDBShopRepository(database: db, storagePaths: .temporaryFixture())
    for i in 0..<2000 {
        _ = try await repo.upsertCustomer(.fixture(id: "cust_\(i)", fullName: "Khach \(i)", phone: "090\(String(format: "%07d", i))", zalo: "Zalo_\(i)"))
    }
    let clock = ContinuousClock()
    var found: [Customer] = []
    let elapsed = try await clock.measure { found = try await repo.searchCustomers(query: "Zalo_1988", limit: 20) }
    #expect(found.contains { $0.zaloAccount == "Zalo_1988" })
    #expect(elapsed < .milliseconds(100))
}

@Test func cloneOrderAndBackupAndPurgePreserveCRMHistory() async throws {
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: tmp) }
    let paths = StoragePaths(rootDirectory: tmp)
    let db = try AppDatabase(path: paths.dbFileURL.path)
    let repo = GRDBShopRepository(database: db, storagePaths: paths)

    let cust = try await repo.upsertCustomer(.fixture(id: "cust_vip", fullName: "Minh Anh"))
    let agg = try await repo.createOrder(.fixture(customerId: cust.id, paperSize: .a4, paidAmountVnd: 30_000, totalAmountVnd: 50_000))
    _ = try await repo.updateOrderStatus(orderId: agg.order.id, to: .delivered)

    let cloned = try await repo.cloneOrder(sourceOrderId: agg.order.id, newOrderName: nil)
    #expect(cloned.order.paperSize == .a4)
    #expect(cloned.order.status == .new)
    #expect(cloned.order.paidAmountVnd == 0)

    let backupSvc = SQLiteBackupService(database: db, backupsDir: paths.backupsDir)
    for _ in 0..<16 { _ = try await backupSvc.performSafeBackup(keepLastCount: 14) }
    let backups = try FileManager.default.contentsOfDirectory(at: paths.backupsDir, includingPropertiesForKeys: nil)
    #expect(backups.count == 14)

    let purgeSvc = DeliveredOrderPurgeService(database: db, storagePaths: paths)
    _ = try await purgeSvc.purgeDeliveredOrderArtifacts(olderThanDays: 0)
    let reloaded = try await repo.fetchCustomerSummary(id: cust.id)
    #expect(reloaded?.customer.totalOrdersCount == 2)
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `swift test --filter "OrderIngestionAndReorderTests|CRMAndMaintenanceTests"`  
Expected: FAIL.

- [ ] **Step 3: Implement `GRDBShopRepository`, `SQLiteBackupService` & `DeliveredOrderPurgeService`**

Dùng `Database.backup(to:)` của GRDB cho backup nguyên tử không khóa đọc; cập nhật `Customer.totalOrdersCount`, `totalSpentVnd`, `outstandingDebtVnd` trong cùng write transaction.

- [ ] **Step 4: Run tests to verify they pass**

Run: `swift test --filter "OrderIngestionAndReorderTests|CRMAndMaintenanceTests"`  
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/PrintCraftShop/Repositories Sources/PrintCraftShop/Maintenance Tests/PrintCraftShopTests
git commit -m "feat(shop): implement GRDBShopRepository, FTS5 CRM, order cloning, backup, and purge"
```

---

### Task 8: Layout Geometry & Basic Solvers — 1,000 Photos Grid, Repeat, Single, Batch (`PrintCraft2DEngine`)

**Files:**
- Create: `Sources/PrintCraft2DEngine/Geometry/GeometryTypes.swift`
- Create: `Sources/PrintCraft2DEngine/Geometry/CutMarksGenerator.swift`
- Create: `Sources/PrintCraft2DEngine/Layout/BasicLayoutSolvers.swift`
- Test: `Tests/PrintCraft2DEngineTests/GridAndBasicLayoutTests.swift`

**Interfaces:**
- Consumes: `PrintOrder`, `OrderPhotoItem`, `PaperSize`
- Produces: `UnitConverter.mmToPt(_ mm: Double) -> Double`, `LayoutSheetConfiguration`, `PlacedPhotoSlot`, `LayoutResult`, `GridSolver`, `RepeatSolver`, `SingleSolver`, `BatchCollector` (cùng implement `LayoutSolverProtocol`).

- [ ] **Step 1: Write the failing test**

```swift
import Testing
@testable import PrintCraft2DEngine
@testable import PrintCraftCore

@Test func gridSolverPlaces1000Photos6x9On112A4SheetsFast() throws {
    let items = (0..<1000).map { idx in
        OrderPhotoItem.fixture(id: "item_\(idx)", photoWidthMm: 60.0, photoHeightMm: 90.0, quantity: 1)
    }
    let config = LayoutSheetConfiguration(
        paperSize: .a4, customPaperDimensionsMm: nil, layoutMode: .grid,
        marginMm: EdgeInsetsMm(all: 5.0), gapBetweenPhotosMm: 3.0,
        bleedMarginMm: 1.5, hasCutLines: true, cutLineStyle: .marginTicks,
        cutLineThicknessPt: 0.35, cutLineContrastMode: .highContrastDualTone,
        manualCutOptimization: true, showMarginCutLabels: true,
        allowRotation: true, suggestEmptySlotGifts: false
    )
    let result = try GridSolver().solve(items: items, config: config)
    #expect(result.totalPlacedPhotos == 1000)
    #expect(result.totalSheetCount == 112) // 9 photos per sheet -> 111*9 + 1
    #expect(result.sheets[0].slots.count == 9)
}

@Test func customPaperAndOptimalHandCutLinesAvoidPhotoInteriors() throws {
    let customItems = [OrderPhotoItem.fixture(id: "card", photoWidthMm: 63.0, photoHeightMm: 88.0, quantity: 4)]
    let throughCfg = LayoutSheetConfiguration(
        paperSize: .custom, customPaperDimensionsMm: SizeMm(width: 145.0, height: 195.0),
        layoutMode: .grid, marginMm: EdgeInsetsMm(all: 6.0), gapBetweenPhotosMm: 3.0,
        bleedMarginMm: 0.0, hasCutLines: true, cutLineStyle: .fullThroughLines,
        cutLineThicknessPt: 0.35, cutLineContrastMode: .highContrastDualTone,
        manualCutOptimization: true, showMarginCutLabels: true,
        allowRotation: false, suggestEmptySlotGifts: false
    )
    let res = try GridSolver().solve(items: customItems, config: throughCfg)
    #expect(res.totalSheetCount == 1)
    #expect(res.sheets[0].paperDimensionsMm == SizeMm(width: 145.0, height: 195.0))
    #expect(res.sheets[0].straightCutLineCount >= 4)
    // Review Focus #6: fullThroughLines must never cross inside any photo trim frame
    for seg in res.cutMarksPerSheet[0] {
        for slot in res.sheets[0].slots {
            #expect(!slot.frameMm.strictlyContainsInterior(segment: seg))
        }
    }
    // Deduplicated sharedCutLines when gap == 0 (3x4 49/A4)
    let id49 = try SpecializedTemplateSolver.solveID3x4(
        items: [OrderPhotoItem.fixture(id: "id", photoWidthMm: 30, photoHeightMm: 40, quantity: 49)],
        paperSize: .a4, borderlessMax49: true
    )
    let verticalSeams = Set(id49.cutMarksPerSheet[0].filter { abs($0.startMm.xMm - $0.endMm.xMm) < 0.01 }.map { Int(($0.startMm.xMm * 100).rounded()) })
    #expect(verticalSeams.count == id49.cutMarksPerSheet[0].filter { abs($0.startMm.xMm - $0.endMm.xMm) < 0.01 }.count)
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `swift test --filter GridAndBasicLayoutTests`  
Expected: FAIL.

- [ ] **Step 3: Implement `GeometryTypes`, `CutMarksGenerator` & `BasicLayoutSolvers`**

Tính bước lưới `pitch = trimSize + gap`, sinh `bleedFrameMm` giới hạn trong `min(bleedMarginMm, gap / 2.0)` trên cạnh trong và `min(bleedMarginMm, margin)` trên cạnh ngoài; cài đặt đủ 4 kiểu đường cắt tay (`marginTicks`, `fullThroughLines` trừ bỏ đoạn đi xuyên ruột ảnh, `sharedCutLines` khử trùng lặp khi `gap == 0`, `cornerTicks`), tính `straightCutLineCount` và hỗ trợ `BatchCollector` gán `originOrderId`.

- [ ] **Step 4: Run test to verify it passes**

Run: `swift test --filter GridAndBasicLayoutTests`  
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/PrintCraft2DEngine/Geometry Sources/PrintCraft2DEngine/Layout/BasicLayoutSolvers.swift Tests/PrintCraft2DEngineTests/GridAndBasicLayoutTests.swift
git commit -m "feat(2d-engine): add mm/pt geometry, cut marks, and Grid/Repeat/Single/Batch solvers"
```

---

### Task 9: `MultiSizeMaxRectsSolver` (76–91% Paper Utilization) & Specialized Templates (`PrintCraft2DEngine`)

**Files:**
- Create: `Sources/PrintCraft2DEngine/Layout/MultiSizeMaxRectsSolver.swift`
- Create: `Sources/PrintCraft2DEngine/Layout/SpecializedTemplateSolver.swift`
- Test: `Tests/PrintCraft2DEngineTests/MultiSizeAndBatchTests.swift`
- Test: `Tests/PrintCraft2DEngineTests/SpecializedTemplatesTests.swift`

**Interfaces:**
- Produces: `MultiSizeMaxRectsSolver: LayoutSolverProtocol`, `SpecializedTemplateSolver` (`solveID3x4`, `solvePolaroidMini`, `solvePhotoboothStrip`, `detectEmptySlotGiftCandidates`, `computeAspectPreservingFrameRect`).

- [ ] **Step 1: Write the failing tests (including Review Focus #4)**

```swift
import Testing
@testable import PrintCraft2DEngine
@testable import PrintCraftCore

@Test func multiSizeAchieves76To91PercentUtilizationAndRejectsOversize() throws {
    let mixedItems = [
        OrderPhotoItem.fixture(id: "a", photoWidthMm: 60, photoHeightMm: 90, quantity: 3),
        OrderPhotoItem.fixture(id: "b", photoWidthMm: 100, photoHeightMm: 150, quantity: 2),
        OrderPhotoItem.fixture(id: "c", photoWidthMm: 30, photoHeightMm: 40, quantity: 4),
    ]
    let cfg = LayoutSheetConfiguration(
        paperSize: .a4, customPaperDimensionsMm: nil, layoutMode: .multiSize,
        marginMm: EdgeInsetsMm(all: 4.0), gapBetweenPhotosMm: 2.0,
        bleedMarginMm: 1.0, hasCutLines: true, cutLineStyle: .marginTicks,
        cutLineThicknessPt: 0.35, cutLineContrastMode: .highContrastDualTone,
        manualCutOptimization: true, showMarginCutLabels: true,
        allowRotation: true, suggestEmptySlotGifts: true
    )
    let res = try MultiSizeMaxRectsSolver().solve(items: mixedItems, config: cfg)
    #expect(res.totalSheetCount == 1)
    #expect(res.paperUtilizationPercent >= 76.0 && res.paperUtilizationPercent <= 91.0)
    #expect(res.sheets[0].straightCutLineCount > 0)

    let huge = [OrderPhotoItem.fixture(id: "oversize", photoWidthMm: 250, photoHeightMm: 320, quantity: 1)]
    #expect(throws: LayoutError.self) { _ = try MultiSizeMaxRectsSolver().solve(items: huge, config: cfg) }
}

@Test func id3x4AndPolaroidMiniMatchExactCardCounts() throws {
    let portrait = [OrderPhotoItem.fixture(id: "id", photoWidthMm: 30, photoHeightMm: 40, quantity: 49)]
    let a4Max = try SpecializedTemplateSolver.solveID3x4(items: portrait, paperSize: .a4, borderlessMax49: true)
    #expect(a4Max.totalSheetCount == 1 && a4Max.sheets[0].slots.count == 49)

    let p10x15 = try SpecializedTemplateSolver.solveID3x4(items: Array(portrait.map { var c = $0; c.quantity = 10; return c }), paperSize: .p10x15, borderlessMax49: true)
    #expect(p10x15.totalSheetCount == 1 && p10x15.sheets[0].slots.count == 10)
    #expect(p10x15.sheets[0].slots.allSatisfy { $0.isRotated90 })

    let polaroids = [OrderPhotoItem.fixture(id: "pol", photoWidthMm: 54, photoHeightMm: 86, quantity: 10, isPolaroidMini: true)]
    let polRes = try SpecializedTemplateSolver.solvePolaroidMini(items: polaroids, borderStyle: .thickBase)
    #expect(polRes.totalSheetCount == 1 && polRes.sheets[0].slots.count == 10)
    #expect(polRes.sheets[0].slots[0].frameMm.size == SizeMm(width: 86, height: 54))
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `swift test --filter "MultiSizeAndBatchTests|SpecializedTemplatesTests"`  
Expected: FAIL.

- [ ] **Step 3: Implement `MultiSizeMaxRectsSolver` & `SpecializedTemplateSolver`**

Dùng MaxRects-BSSF kết hợp sắp xếp ưu tiên diện tích giảm dần + guillotine strip preference để dễ xén dao cơ khí; xử lý chính xác 49/A4 shared-cutline (`marginX=0, gapX=0`), 36/A4 an toàn, 10/10x15 xoay ngang (`marginY=0, gapY=0`), Polaroid Mini `54×86` (`2×5` xoay ngang), Photobooth 4 ô, và gợi ý tối đa 2 ô trống tặng khách.

- [ ] **Step 4: Run tests to verify they pass**

Run: `swift test --filter "MultiSizeAndBatchTests|SpecializedTemplatesTests"`  
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/PrintCraft2DEngine/Layout Tests/PrintCraft2DEngineTests/MultiSizeAndBatchTests.swift Tests/PrintCraft2DEngineTests/SpecializedTemplatesTests.swift
git commit -m "feat(2d-engine): implement MultiSize MaxRects solver and ID/Polaroid/Photobooth presets"
```

---

### Task 10: Intake, Non-Destructive CoreImage Pipeline, DPI, ColorSync & PDF Extraction (`PrintCraft2DEngine`)

**Files:**
- Create: `Sources/PrintCraft2DEngine/Imaging/OrderIntakeService.swift`
- Create: `Sources/PrintCraft2DEngine/Imaging/DpiAnalyzer.swift`
- Create: `Sources/PrintCraft2DEngine/Imaging/CoreImageAdjustmentPipeline.swift`
- Create: `Sources/PrintCraft2DEngine/Imaging/ColorSyncSoftProofing.swift`
- Create: `Sources/PrintCraft2DEngine/Imaging/PdfPageExtractor.swift`
- Test: `Tests/PrintCraft2DEngineTests/ImageAdjustmentAndDpiTests.swift`

**Interfaces:**
- Produces: `OrderIntakeService`, `DpiAnalyzer`, `CoreImageAdjustmentPipeline: ImageProcessingPipelineProtocol`, `ColorSyncSoftProofing`, `PdfPageExtractor: PdfExtractionServiceProtocol`.

- [ ] **Step 1: Write the failing test**

```swift
import CryptoKit
import Foundation
import Testing
@testable import PrintCraft2DEngine
@testable import PrintCraftCore

@Test func nonDestructiveFiltersAndDpiWarningPreserveOriginalFileSha256() throws {
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmp) }

    let srcURL = try TestImageFixture.writePng(at: tmp.appendingPathComponent("lowres.png"), width: 600, height: 800)
    let beforeHash = SHA256.hash(data: try Data(contentsOf: srcURL))

    let dpi = DpiAnalyzer.compute(pixelWidth: 600, pixelHeight: 800, targetMm: SizeMm(width: 100, height: 150), cropZoom: 1.0)
    #expect(dpi.effectiveDpi < 200.0)
    #expect(dpi.isBlurryWarning == true)

    let item = OrderPhotoItem.fixture(id: "i1", brightness: 12, contrast: 8, temperature: -10, colorPreset: .brightSkin)
    let preview = try CoreImageAdjustmentPipeline().renderPreviewCGImage(
        item: item, sourceURL: srcURL, targetPixelSize: CGSize(width: 400, height: 600), softProofIccURL: nil
    )
    #expect(preview.width == 400 && preview.height == 600)
    #expect(SHA256.hash(data: try Data(contentsOf: srcURL)) == beforeHash)
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `swift test --filter ImageAdjustmentAndDpiTests`  
Expected: FAIL.

- [ ] **Step 3: Implement the 5 Imaging services**

Dùng Metal-backed `CIContext`, `CGImageSource` sinh thumbnail HEIC `~20 KB` vào `Caches/thumbnails/`, `ColorSync` `CGColorConversionInfo` cho soft proofing, và `PDFKit` đọc trang PDF giữ hướng xoay chuẩn.

- [ ] **Step 4: Run test to verify it passes**

Run: `swift test --filter ImageAdjustmentAndDpiTests`  
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/PrintCraft2DEngine/Imaging Tests/PrintCraft2DEngineTests/ImageAdjustmentAndDpiTests.swift
git commit -m "feat(2d-engine): add non-destructive CoreImage Metal pipeline, ColorSync proofing, DPI & PDF extraction"
```

---

### Task 11: Streaming 300 DPI PDF Exporter, 4-Edge Calibration & Direct Print (`PrintCraft2DEngine`)

**Files:**
- Create: `Sources/PrintCraft2DEngine/Printing/CalibrationTestSheetGenerator.swift`
- Create: `Sources/PrintCraft2DEngine/Printing/StreamingPdfExporter.swift`
- Create: `Sources/PrintCraft2DEngine/Printing/DirectPrintManager.swift`
- Test: `Tests/PrintCraft2DEngineTests/PdfAccuracyAndCalibrationTests.swift`
- Test: `Tests/PrintCraft2DEngineTests/StreamingPdfBenchmarkTests.swift`

**Interfaces:**
- Produces: `CalibrationTestSheetGenerator`, `StreamingPdfExporter: PdfExportServiceProtocol`, `DirectPrintManager: DirectPrintServiceProtocol`.

- [ ] **Step 1: Write the failing tests (Review Focus #1 & #3)**

```swift
import Foundation
import PDFKit
import Testing
@testable import PrintCraft2DEngine
@testable import PrintCraftCore

@Test func exportedPdfMediaBoxMatchesA4AndCustomPaperWithinPointOneMmAndAppliesRigidShift() async throws {
    let layout = try SpecializedTemplateSolver.solveID3x4(
        items: [OrderPhotoItem.fixture(id: "id1", photoWidthMm: 30, photoHeightMm: 40, quantity: 49)],
        paperSize: .a4, borderlessMax49: true
    )
    let outURL = FileManager.default.temporaryDirectory.appendingPathComponent("test_id_a4.pdf")
    defer { try? FileManager.default.removeItem(at: outURL) }
    // Export + inspect PDFDocument page mediaBox against 210x297 mm (+/- 0.1 mm)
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
    let customOut = FileManager.default.temporaryDirectory.appendingPathComponent("test_custom_130x190.pdf")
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

@Test func export1000Photos6x9StaysUnderMemoryAndTimeBudget() async throws {
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmp) }

    let sharedPhoto = try TestImageFixture.writeJpeg(at: tmp.appendingPathComponent("sample_4k.jpg"), width: 3000, height: 4500)
    let items = (0..<1000).map { OrderPhotoItem.fixture(id: "i_\($0)", photoWidthMm: 60, photoHeightMm: 90, quantity: 1) }
    let urls = Dictionary(uniqueKeysWithValues: items.map { ($0.id, sharedPhoto) })
    let itemsById = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
    let layout = try GridSolver().solve(items: items, config: .a4Standard(margin: 5, gap: 3, bleed: 1.5))

    let rssBefore = ProcessMemoryProbe.residentBytes()
    let clock = ContinuousClock()
    let outPdf = tmp.appendingPathComponent("batch_1000.pdf")
    let elapsed = try await clock.measure {
        _ = try await StreamingPdfExporter().exportLayoutToPdf(
            layout: layout, itemsById: itemsById, resolvedSourceURLs: urls,
            printerConfig: nil, applyPrinterCalibration: false,
            outputPdfURL: outPdf, targetDpi: 300, onProgress: { _ in }
        )
    }
    let rssPeakDeltaMb = Double(ProcessMemoryProbe.peakSince(baseline: rssBefore)) / 1_048_576.0
    #expect(elapsed <= .seconds(120))
    #expect(rssPeakDeltaMb < 600.0)
    #expect(PDFDocument(url: outPdf)?.pageCount == 112)
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `swift test --filter "PdfAccuracyAndCalibrationTests|StreamingPdfBenchmarkTests"`  
Expected: FAIL.

- [ ] **Step 3: Implement `CalibrationTestSheetGenerator`, `StreamingPdfExporter` & `DirectPrintManager`**

- Stream từng trang bằng `CGPDFContextCreateWithURL`, bao từng slot trong `autoreleasepool`, dùng `CGImageSourceCreateThumbnailAtIndex` ở đúng pixel 300 DPI.
- Hỗ trợ vẽ `PDFPage.draw(with: .mediaBox, to:)` cho thiệp mời vector, clip bo góc, kẹp bleed `min(bleed, gap/2)`, chuyển CMYK qua `ColorSync` khi `outputColorSpace == .cmyk`.
- `DirectPrintManager` cấu hình `NSPrintInfo`: `scalingFactor = 1.0`, `horizontalPagination = .clip`, `verticalPagination = .clip`, luôn áp dụng `rigidCenteringShiftMm()`.

- [ ] **Step 4: Run tests to verify they pass**

Run: `swift test --filter "PdfAccuracyAndCalibrationTests|StreamingPdfBenchmarkTests"`  
Expected: PASS (xác nhận thời gian `< 120s` và đỉnh RAM `< 600 MB` ngay trên MacBook Pro M4 Pro).

- [ ] **Step 5: Commit**

```bash
git add Sources/PrintCraft2DEngine/Printing Tests/PrintCraft2DEngineTests
git commit -m "feat(2d-engine): add streaming 300 DPI PDF exporter, CMYK/sRGB ColorSync, calibration & 1:1 print"
```

---

### Task 12: Model Hub (SHA-256 Verified), `FastBatchCoreMLUpscaler`, `SeedVR2MLXUpscaler` & LAB Color Matcher (`PrintCraftAI`)

**Files:**
- Create: `Sources/PrintCraftAI/ModelHub/ModelCatalog.swift`
- Create: `Sources/PrintCraftAI/ModelHub/Sha256VerifiedDownloader.swift`
- Create: `Sources/PrintCraftAI/Upscalers/LabColorMatcher.swift`
- Create: `Sources/PrintCraftAI/Upscalers/FastBatchCoreMLUpscaler.swift`
- Create: `Sources/PrintCraftAI/Upscalers/SeedVR2MLXUpscaler.swift`
- Test: `Tests/PrintCraftAITests/ModelHubTests.swift`
- Test: `Tests/PrintCraftAITests/UpscalerAndPdfExtractTests.swift`

**Interfaces:**
- Consumes: `MemoryArbiter`, `InstalledAIModel`, `StoragePaths`, `MLX-Swift`
- Produces: `ModelCatalog`, `Sha256VerifiedDownloader: AIModelHubProtocol`, `LabColorMatcher`, `FastBatchCoreMLUpscaler: ImageUpscalerProtocol`, `SeedVR2MLXUpscaler: ImageUpscalerProtocol`.

- [ ] **Step 1: Write the failing tests (including Review Focus #5)**

```swift
import Foundation
import Testing
@testable import PrintCraftAI
@testable import PrintCraftCore

@Test func downloaderRejectsChecksumMismatchAndUnpinnedUrls() async throws {
    let downloader = Sha256VerifiedDownloader(storagePaths: .temporaryFixture())
    await #expect(throws: AIError.untrustedModelSource) {
        _ = try await downloader.downloadCustomURL(URL(string: "https://example.com/evil.bin")!)
    }
    await #expect(throws: AIError.checksumMismatch) {
        try await downloader.verifyFile(at: TestImageFixture.tempFile(data: Data("bad".utf8)), expectedSha256: String(repeating: "a", count: 64))
    }
}

@Test func seedVR2EnforcesTilingFor7BAndLabColorPreservation() async throws {
    let arbiter = MemoryArbiter(systemPhysicalMemoryGb: 24.0, maxSafeAiBudgetGb: 17.5)
    let upscaler = SeedVR2MLXUpscaler(memoryArbiter: arbiter)
    let req7B = UpscaleRequest(
        itemId: "item_1", sourceURL: URL(fileURLWithPath: "/tmp/in.png"),
        scaleFactor: 2, tier: .seedVR2Restore, modelId: "seedvr2-7b-q4",
        preserveOriginalColorLab: true, enableVaeTiling: false, tileSizePx: 512
    )
    let effective = upscaler.resolvedRequest(req7B)
    #expect(effective.enableVaeTiling == true)
    #expect(effective.preserveOriginalColorLab == true)
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `swift test --filter "ModelHubTests|UpscalerAndPdfExtractTests"`  
Expected: FAIL.

- [ ] **Step 3: Implement `ModelCatalog`, `Sha256VerifiedDownloader`, `LabColorMatcher` & both Upscalers**

Catalog liệt kê sẵn `real-esrgan-x4-coreml`, `gfpgan-face-restore-coreml`, `seedvr2-3b-mlx-int8` (mặc định khuyến nghị), `seedvr2-3b-mlx-fp16`, `seedvr2-7b-q4`, và các model 3D macOS mở (`Hunyuan3D-2mini-Turbo`, `Hunyuan3D-2mv-Turbo`, `TripoSR`, `TripoSG`, `Pixal3D-MLX`, `TRELLIS 512`).

- [ ] **Step 4: Run tests to verify they pass**

Run: `swift test --filter "ModelHubTests|UpscalerAndPdfExtractTests"`  
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/PrintCraftAI Tests/PrintCraftAITests
git commit -m "feat(ai): add SHA-256 Model Hub, Core ML fast upscaler, and MLX-Swift SeedVR2 with LAB color matching"
```

---

### Task 13: Phase 2/3 Bridge Seam (`form3d` Parity + Gemini AI Pro) & MacOS 3D Model Catalog (`PrintCraft3DBridge`)

**Files:**
- Create: `Sources/PrintCraft3DBridge/Contracts/Seam3DProtocols.swift`
- Create: `Sources/PrintCraft3DBridge/Contracts/GeminiCreativeSeam.swift`
- Create: `Sources/PrintCraft3DBridge/Catalog/OpenSourceMacOS3DModelCatalog.swift`
- Test: `Tests/PrintCraft3DBridgeTests/SeamContractTests.swift`

**Interfaces:**
- Produces: `Model3DEngineKind`, `Studio3DStep`, `TurnaroundSheetCalibration`, `ViewportShadingMode`, `OrthoCameraView`, `GeminiConnectorMode`, `PrintStylePreset`, `CloudPrivacyConsentToken`, `GeminiCreativeStudioProtocol`, `Generation3DWorkerProtocol`, `MeshPrintPrepProtocol`, `CutRegion`, `ConnectorKind`, `JointKind`, `OpenSourceMacOS3DModelCatalog`, `Environment3DProbe` (read-only check for `uv`, Xcode C++, and optional `agy` CLI path).

- [ ] **Step 1: Write the failing test**

```swift
import Testing
@testable import PrintCraft3DBridge

@Test func catalogIncludesAll6MacOSOpenSource3DEnginesAndDefaultsColabOff() async {
    let engines = OpenSourceMacOS3DModelCatalog.allModels
    #expect(engines.count == 6)
    #expect(engines.contains { $0.engine == .hunyuan3d2MiniTurbo && $0.isRecommendedDefault })
    #expect(engines.contains { $0.engine == .pixal3dMlx })
    #expect(engines.contains { $0.engine == .trellis512 })
    let probe = await Environment3DProbe.current().checkEnvironment()
    #expect(probe.isRemoteColabEnabledByDefault == false)
    #expect(Studio3DStep.allCases.count == 5)
    #expect(PrintStylePreset.allCases.contains(.turnaround2x2Ortho))
    #expect(PrintStylePreset.allCases.contains(.chibiVinylToy))
    #expect(GeminiConnectorMode.allCases.contains(.agyGoogleOnePro))
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `swift test --filter SeamContractTests`  
Expected: FAIL.

- [ ] **Step 3: Implement `Seam3DProtocols`, `GeminiCreativeSeam` & `OpenSourceMacOS3DModelCatalog`**

Khớp chính xác [Future3DSeamContract.md](file:///Users/nguyenducvuong/Documents/2-3D_printer_project/specs/001-unified-studio-2d-mvp/contracts/Future3DSeamContract.md).

- [ ] **Step 4: Run test to verify it passes**

Run: `swift test --filter SeamContractTests`  
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add Sources/PrintCraft3DBridge Tests/PrintCraft3DBridgeTests
git commit -m "feat(3d-bridge): add Phase 2/3 form3d parity, Gemini AI Pro seam protocols, and macOS 3D catalog"
```

---

### Task 14: Bundled 50 Seasonal Frames, VI/EN Localization, Light/Dark Apple HIG UI (`PrintCraftApp`)

**Files:**
- Create: `Sources/PrintCraft2DEngine/Resources/SeasonalFrames/` (50 vector/PNG assets với đủ 8 mẫu Giáng sinh chủ đạo) & `SeasonalFrameBundle.swift`
- Create: `Sources/PrintCraftApp/Resources/Localizable.xcstrings` (`defaultLocalization: "vi"` + full `"en"` translations)
- Create: `Sources/PrintCraftApp/App/{PrintCraftStudioApp,NavigationShellView}.swift`
- Create: `Sources/PrintCraftApp/PhotoStudio2D/{PhotoWorkspaceView,Canvas1to1View,LayoutConfigSidebarView,TemplateGalleryView,CropPanOverlayView,ColorAdjustmentPanelView,AIUpscaleCompareView}.swift`
- Create: `Sources/PrintCraftApp/ShopOps/{KanbanBoardView,CustomerCRMView,PricingConfigView,StorageBackupSettingsView}.swift`
- Create: `Sources/PrintCraftApp/Printers/PrinterCalibrationView.swift`
- Create: `Sources/PrintCraftApp/ModelHubUI/UnifiedModelHubView.swift`
- Create: `Sources/PrintCraftApp/Studio3DPreview/Studio3DPreviewView.swift`
- Test: `Tests/PrintCraft2DEngineTests/SeasonalFrameBundleTests.swift`
- Test: `Tests/PrintCraftCoreTests/LocalizationAndAppearanceTests.swift`

**Interfaces:**
- Consumes: `GRDBShopRepository`, `LayoutSolverProtocol`, `StreamingPdfExporter`, `DirectPrintManager`, `CoreImageAdjustmentPipeline`, `SeedVR2MLXUpscaler`, `FastBatchCoreMLUpscaler`, `Sha256VerifiedDownloader`, `OpenSourceMacOS3DModelCatalog`, `SeasonalFrameBundle`, `AppPreferences`, `MacBookResourceMonitor`
- Produces: Full Apple HIG macOS desktop UI (`NavigationSplitView`, vibrancy, `.inspector`, Light/Dark/System theme giữ nền tờ giấy 1:1 màu trắng `#FFFFFF`, Tiếng Việt ưu tiên mặc định & Tiếng Anh chuyển đổi tức thì, 4-step 2D workflow, Onboarding overlay, custom paper/frame + manual hand-cut line controls, Crop/Pan + color + SeedVR2 split slider, Kanban/CRM/Pricing/Presets/Backup-Purge, Printer Calibration & ICC Soft Proofing, Model Hub, và màn hình Phase 2/3 3D Studio + Gemini Creative roadmap trung thực).

- [ ] **Step 1: Create `SeasonalFrameBundleTests` and `LocalizationAndAppearanceTests` (Review Focus #6)**

```swift
import Foundation
import Testing
@testable import PrintCraft2DEngine
@testable import PrintCraftCore

@Test func all50SeasonalFrameResourcesExistInBundle() {
    #expect(SeasonalFrameBundle.allFrameIDs.count == 50)
    #expect(SeasonalFrameBundle.overlayURL(forFrameId: "tpl_xmas_snow_ice") != nil)
}

@Test func vietnameseDefaultAndWhitePaperSurfaceAcrossThemes() throws {
    let prefs = AppPreferences.defaultPreferences
    #expect(prefs.language == .vietnamese)
    #expect(CanvasSurfacePolicy.sheetPaperHexColor(for: .dark) == "#FFFFFF")
    #expect(CanvasSurfacePolicy.sheetPaperHexColor(for: .light) == "#FFFFFF")
    let catalogURL = URL(fileURLWithPath: "Sources/PrintCraftApp/Resources/Localizable.xcstrings")
    let data = try Data(contentsOf: catalogURL)
    let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
    #expect((json?["sourceLanguage"] as? String) == "vi")
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `swift test --filter "all50SeasonalFrameResourcesExistInBundle|vietnameseDefaultAndWhitePaperSurfaceAcrossThemes"`  
Expected: FAIL.

- [ ] **Step 3: Bundle the 50 seasonal frames, create `Localizable.xcstrings` (`vi`/`en`), and build all `PrintCraftApp` Apple HIG SwiftUI/AppKit views**

Đảm bảo `Canvas1to1View` hỗ trợ zoom 1:1 theo tỷ lệ DPI màn hình và giữ nền tờ giấy `#FFFFFF` trong cả Light & Dark Mode, drag-to-swap slot, chọn 4 kiểu đường cắt tay + hiển thị nét hai tông, double-click mở `CropPanOverlayView`, `AIUpscaleCompareView` có thanh trượt Trước/Sau + chọn tier Nhanh vs SeedVR2, và `DirectPrintManager` luôn hiện nhắc nhở in thử 1 tờ trước khi chạy hàng loạt.

- [ ] **Step 4: Build entire app target & pass full test suite**

Run: `swift build && swift test --parallel`  
Expected: PASS (0 errors, toàn bộ test các target xanh).

- [ ] **Step 5: Commit**

```bash
git add Sources/PrintCraft2DEngine/Resources Sources/PrintCraftApp Tests/PrintCraft2DEngineTests Tests/PrintCraftCoreTests
git commit -m "feat(app): build Apple HIG macOS UI (Light/Dark + VI/EN) and 50 seasonal frames"
```

---

### Task 15: End-to-End Quickstart Validation, Packaging `.dmg` & Graphify Update

**Files:**
- Create: `Scripts/package_dmg.sh`

**Interfaces:**
- Produces: Reproducible arm64 Release `.app` and `.dmg` in `release/` (without embedding 15 GB optional AI weights).

- [ ] **Step 1: Verify `package_dmg.sh` and `quickstart.md` V1/V2 gate script**

Write shell check validating Release build codesign verification (`codesign --verify --deep`) and zero wildcard CORS / arbitrary binary path symbols in `Sources/`.

- [ ] **Step 2: Run full test & benchmark suite in Release mode**

Run: `swift test -c release`  
Expected: PASS (xác nhận `1.000 ảnh 6×9` <= 120s, đỉnh RAM < 600 MB, sai số PDF <= 0.1 mm).

- [ ] **Step 3: Implement `Scripts/package_dmg.sh` and execute Release bundle check**

Run: `chmod +x Scripts/package_dmg.sh && swift build -c release`  
Expected: Build thành công `.arm64-apple-macosx/release/PrintCraftApp`.

- [ ] **Step 4: Update Graphify knowledge graph**

Run: `/Users/nguyenducvuong/.local/bin/graphify update .`  
Expected: Graphify updates AST + semantic nodes reflecting implemented Swift modules cleanly.

- [ ] **Step 5: Commit**

```bash
git add Scripts/package_dmg.sh graphify-out
git commit -m "chore(release): add macOS arm64 DMG packaging script and update knowledge graph"
```

---

## Roadmap Beyond Phase 1 (Separate Subsequent Plans — Details in [docs/ROADMAP.md](file:///Users/nguyenducvuong/Documents/2-3D_printer_project/docs/ROADMAP.md))
- **Phase 2 Plan (`002-gemini-creative-and-3d-studio`)**: Gemini Creative Studio (tận dụng gói Google One AI Pro qua `agy` CLI chọn bằng `NSOpenPanel` + tùy chọn Gemini API Key trong macOS Keychain, opt-in privacy gate, `< 50 MB` RAM) cho tạo/sửa/chuyển phong cách in 2D & 3D + kế thừa 100% `form3d` (Studio 5 bước, Lite 4 bước có Interactive Crosshair & height/baseline normalize & hoán đổi 4 góc, Replay/Demo, Project Drawer `proj_XXXX`, Background Jobs, Python `uv` on-demand worker qua Unix socket `0600`, Apple Silicon 3D Model Hub, SceneKit/Metal 120Hz viewport, giá 3D `perHeightMm`/`perVolumeCm3`).
- **Phase 3 Plan (`003-3d-manifold-print-prep` — Final Phase)**: C++20 `Manifold` static integration via Swift C++ Interop for `scopedBoundingBox` & plane part splitting, radial-tolerance dowels/dovetails exported flat on `Z = 0`, thin-wall blocking checks, and atomic articulated joints.
