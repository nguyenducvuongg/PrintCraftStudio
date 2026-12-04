# Implementation Plan: PrintCraft Studio — Hợp Nhất Shop Ops Core & 2D Photo Print Studio (Giai Đoạn 1)

**Branch**: `001-unified-studio-2d-mvp` | **Date**: 2026-12-05 | **Spec**: [spec.md](file:///Users/nguyenducvuong/Documents/2-3D_printer_project/specs/001-unified-studio-2d-mvp/spec.md)

**Input**: Feature specification from `/specs/001-unified-studio-2d-mvp/spec.md`

## Summary

Xây dựng ứng dụng desktop bản địa macOS (**PrintCraft Studio**) bằng **Swift 6 Native** phục vụ xưởng in ảnh thương mại & in mô hình 3D. Giai đoạn 1 (`001-unified-studio-2d-mvp`) bàn giao hoàn chỉnh hệ thống vận hành xưởng hợp nhất (**Shop Ops Core**: SQLite WAL + FTS5 qua GRDB.swift, CRM, Kanban 4 cột + lọc công nợ, bảng giá bậc thang, preset, sao lưu/dọn rác, Model Hub, Apple HIG Dark/Light Mode + song ngữ Việt ưu tiên/Anh, giám sát nhiệt/pin MacBook), trọn vẹn **2D Photo Print Studio** (quy trình 4 bước, canvas xem trước 1:1 luôn giữ nền giấy trắng, dàn trang 6 chế độ gồm `Multi-size` bin packing đạt 76–91% diện tích giấy, 1.000 ảnh 6×9 cm → 112 tờ A4 trong ≤ 2 phút, khổ ảnh & khổ giấy tùy biến + đường cắt tay tối ưu, ảnh thẻ 3×4, Polaroid, Photobooth, 50 khung theo mùa, chỉnh ảnh không phá hủy, trích xuất PDF thiệp mời, cảnh báo mờ < 200 DPI, làm nét AI 2 mức gồm Core ML + MLX-Swift `SeedVR2`, xuất PDF 300 DPI, căn lề máy in 4 cạnh, ColorSync ICC Soft Proofing và in thẳng 1:1), đồng thời mở sẵn seam sạch cho Giai đoạn 2 (Gemini Creative Studio kết nối gói Google One AI Pro/`agy` + kế thừa 100% quy trình `form3d` qua Python `uv` Worker) và Giai đoạn 3 (C++20 `Manifold` tách part/khớp/chốt làm sau cùng). Lộ trình tổng thể được chi tiết hóa tại [docs/ROADMAP.md](../../docs/ROADMAP.md).

## Technical Context

**Language/Version**: Swift 6.4.2 (`swift-tools-version: 6.0`, strict concurrency `Sendable` / `actor`), C++20 Interop (dành seam Phase 3 `Manifold`), Python 3.11–3.13 via `uv` (dành seam Phase 2 3D Worker).  
**Primary Dependencies**: `GRDB.swift` (SQLite 3 WAL + FTS5), `MLX-Swift` (`SeedVR2` native Apple Silicon inference), Apple Native Frameworks (`SwiftUI`, `AppKit`, `CoreImage` Metal, `ColorSync`, `PDFKit`, `CoreML`, `ImageIO`, `UniformTypeIdentifiers`, `CryptoKit`), cùng tài nguyên đồ họa đóng gói (50 khung Giáng sinh/lễ hội vector/PNG).  
**Storage**: SQLite Zero-BLOB tại `~/Library/Application Support/PrintCraftStudio/db/studio.sqlite` + `db/backups/`; Security-Scoped Bookmarks cho ảnh 2D; thumbnail cache `~20 KB` và tạm xử lý tại `~/Library/Caches/PrintCraftStudio/`; thư mục `projects/` và `models/` cấu hình được sang SSD ngoài.  
**Testing**: Swift Testing (`import Testing`) & `XCTest` (`swift test`), bao gồm kiểm thử hiệu năng streaming 1.000 ảnh, kiểm thử kích thước PDF 1:1 (`PDFDocument` / `CGPDFPage` MediaBox ±0.1 mm), kiểm thử tỷ lệ sử dụng giấy `Multi-size`, kiểm thử `GRDB` migration/FTS5/tính giá bậc thang và kiểm thử điều phối `MemoryArbiter`.  
**Target Platform**: macOS 15.0+ Apple Silicon (`arm64`, đã kiểm chứng môi trường trên macOS 27.3, Xcode Swift 6.4.2, MacBook Pro Apple M4 Pro 24 GB Unified Memory).  
**Project Type**: Native macOS Desktop Application (Swift Package Manager multi-target + Xcode app target đóng gói `.app`/`.dmg`).  
**Performance Goals**: Dàn & xuất PDF 1.000 ảnh 6×9 cm → 112 tờ A4 trong `<= 120 giây`; tính lại bố cục xem trước `< 50 ms` với đơn thường và `< 250 ms` với lô 1.000 ảnh; tìm kiếm CRM FTS5 `< 100 ms`; hiệu suất giấy `Multi-size` `76%–91%`.  
**Constraints**: Đỉnh RAM khi xuất PDF 1.000 ảnh `< 600 MB`; tối đa **01 mô hình AI nặng** nạp trong 24 GB Unified Memory (`MemoryArbiter` ngưỡng an toàn `<= 17.5 GB`); Zero-BLOB DB; 0% sửa đổi tệp gốc khách hàng; sai số kích thước in `<= 0.1 mm`; bảo mật cục bộ tuyệt đối (không `CORS *`, whitelist ID regex, xác minh SHA-256 trọng số AI).  
**Scale/Scope**: 6 module SwiftPM (`PrintCraftCore`, `PrintCraftShop`, `PrintCraft2DEngine`, `PrintCraftAI`, `PrintCraft3DBridge`, `PrintCraftApp`), hỗ trợ hàng nghìn khách hàng CRM và đơn hàng ảnh kỷ yếu 1.000+ ảnh/đơn.

## Constitution Check

*GATE: Đã rà soát trước Phase 0 Research và tái xác nhận sau Phase 1 Design.*

| Nguyên lý Hiến pháp | Trạng thái (Pre-Design & Post-Design) | Cách đáp ứng trong thiết kế |
|---|---|---|
| **I. Local-First Privacy & macOS Native Excellence** | **PASS** | 100% logic chạy bản địa trên Swift 6 (`SwiftUI`/`AppKit`, `CoreImage`, `ColorSync`, `PDFKit`, `NSPrintOperation`, `MLX-Swift`, `CoreML`); giao diện chuẩn Apple HIG hỗ trợ Light/Dark (giữ nền tờ giấy 1:1 trắng `#FFFFFF`) & `Localizable.xcstrings` Tiếng Việt mặc định/Tiếng Anh; AI đám mây (Gemini/Colab) tắt mặc định & có cổng opt-in. |
| **II. Strict Modularity & Phased Delivery** | **PASS** | Tách 6 SwiftPM targets độc lập ranh giới rõ; Giai đoạn 1 bàn giao trọn vẹn 2D + Shop Core; seam Phase 2 (`GeminiCreativeStudioProtocol` + full `form3d` parity) & Phase 3 nằm gọn trong `PrintCraft3DBridge` và `order_3d_metadata`. |
| **III. Zero-BLOB Storage & MacBook Memory Discipline** | **PASS** | SQLite chỉ giữ metadata + Bookmark token 1–2 KB; `CGImageSource` thumbnail + `autoreleasepool` stream PDF giữ đỉnh RAM `< 600 MB`; `MemoryArbiter` ép `<= 1` model AI nặng cùng lúc; `MacBookResourceMonitor` giảm tải nền khi nóng/yếu pin. |
| **IV. Security-by-Design** | **PASS** | Loại bỏ hoàn toàn web server `CORS *` và API ghi đường dẫn binary của `form3d`; `agy` chỉ chọn cục bộ qua `NSOpenPanel`, API key chỉ lưu trong macOS Keychain; whitelist `^ord_...` / `^proj_[0-9]{4}$`; bắt buộc kiểm tra SHA-256 khi tải model. |
| **V. Test-Driven Quality & Physical Print Fidelity** | **PASS** | Mọi tính toán mm ↔ pt, `Multi-size` bin packing, giá bậc thang, FTS5, `MemoryArbiter`, bù lề 4 cạnh và khóa `NSPrintInfo.scalingFactor = 1.0` đều có test tự động bắt buộc chạy qua `swift test`. |
| **VI. Honest Capability Boundaries & Knowledge Graph Currency** | **PASS** | UI Xưởng 3D / Tách part Giai đoạn 2–3 chỉ hiển thị trạng thái lộ trình & Model Hub chuẩn bị, không giả lập dựng 3D; `graphify-out/` được khởi tạo và cập nhật theo từng chặng. |

## Project Structure

### Documentation (this feature)

```text
specs/001-unified-studio-2d-mvp/
├── spec.md              # Đặc tả yêu cầu nghiệp vụ (technology-agnostic)
├── checklists/
│   └── requirements.md  # Checklist kiểm chứng chất lượng spec
├── plan.md              # Tài liệu kiến trúc triển khai này
├── research.md          # Phase 0: quyết định kỹ thuật & đối chiếu lựa chọn
├── data-model.md        # Phase 1: lược đồ SQLite WAL+FTS5 & Swift domain models
├── quickstart.md        # Phase 1: kịch bản kiểm chứng end-to-end trên M4 Pro
├── contracts/           # Phase 1: hợp đồng giao diện giữa các module
│   ├── ShopRepositoryContract.md
│   ├── LayoutEngineContract.md
│   ├── RenderAndPrintContract.md
│   ├── AIEnhancementContract.md
│   └── Future3DSeamContract.md
└── tasks.md             # Phase 2 output (/speckit-tasks)
```

### Source Code (repository root — cấu trúc đích sẽ khởi tạo ở pha Implementation)

```text
PrintCraftStudio/
├── Package.swift
├── Sources/
│   ├── PrintCraftCore/
│   │   ├── Models/               # Customer, PrintOrder, OrderPhotoItem, ServiceItem, Preset, Printer, Template, AIModel, AppPreferences
│   │   ├── Storage/              # StoragePaths, SecurityScopedBookmarkService, APFSCoWHelper, IDValidator
│   │   └── Memory/               # MemoryArbiter actor, MacBookResourceMonitor (thermal/memory/battery)
│   ├── PrintCraftShop/
│   │   ├── Database/             # AppDatabase (GRDB WAL + FTS5 migrations + SeedData)
│   │   ├── Repositories/         # GRDBShopRepository (CRM, Kanban, Clone, Batch edits)
│   │   ├── Pricing/              # TieredPricingCalculator, ReceiptFormatter
│   │   └── Maintenance/          # SQLiteBackupService, DeliveredOrderPurgeService
│   ├── PrintCraft2DEngine/
│   │   ├── Geometry/             # UnitConverter (mm <-> pt), PaperRegistry, CutMarksGenerator (manual cutting guides)
│   │   ├── Layout/               # GridSolver, MultiSizeMaxRectsSolver (guillotine corridors), SpecializedTemplateSolver, BatchCollector
│   │   ├── Imaging/              # DpiAnalyzer, CoreImageAdjustmentPipeline, ColorSyncSoftProofing, PdfPageExtractor
│   │   ├── Printing/             # StreamingPdfExporter (dual-tone cut marks + margin labels), DirectPrintManager, CalibrationTestSheetGenerator
│   │   └── Resources/SeasonalFrames/ # 50 Seasonal/Christmas Vector & Overlay Templates (shared by Canvas & PDF export)
│   ├── PrintCraftAI/
│   │   ├── Upscalers/            # FastBatchCoreMLUpscaler, SeedVR2MLXUpscaler, LabColorMatcher
│   │   ├── Background/           # SegmentationRunner (CoreML/ONNX cho bước 2D/3D)
│   │   └── ModelHub/             # ModelCatalog, Sha256VerifiedDownloader
│   ├── PrintCraft3DBridge/       # [Phase 1: Seam + Env/Catalog check; Phase 2: Gemini Studio + uv worker; Phase 3: C++ Manifold]
│   │   ├── Contracts/            # GeminiCreativeStudioProtocol, Generation3DWorkerProtocol, Studio3DPipelineProtocol, MeshPrintPrepProtocol
│   │   └── Catalog/              # OpenSourceMacOS3DModelCatalog
│   └── PrintCraftApp/
│       ├── App/                  # PrintCraftStudioApp (Light/Dark + VI default/EN), NavigationShell, OnboardingOverlay
│       ├── PhotoStudio2D/        # 4-Step Workspace, Canvas1to1View (white paper in Dark/Light), CropPanOverlay, ColorPanel, AIUpscaleCompareView
│       ├── ShopOps/              # KanbanBoardView, CustomerCRMView, PricingConfigView, PresetManagerView
│       ├── Printers/             # PrinterCalibrationView, ICCProfilePickerView
│       ├── ModelHubUI/           # UnifiedModelHubView (2D SeedVR2/CoreML + Phase 2 Gemini/3D catalog)
│       ├── Studio3DPreview/      # Honest Phase 2/3 roadmap workspace (Gemini Creative + full form3d parity + Manifold preview)
│       └── Resources/            # AppIcon, Localizable.xcstrings (vi default + en), CoreML baseline weights
├── Tests/
│   ├── PrintCraftCoreTests/
│   ├── PrintCraftShopTests/
│   ├── PrintCraft2DEngineTests/
│   ├── PrintCraftAITests/
│   └── PrintCraft3DBridgeTests/
└── Scripts/
    └── package_dmg.sh            # Build universal/arm64 .app & signed DMG
```

**Structure Decision**: Chọn cấu trúc **Single SwiftPM Multi-Target Package (`Sources/PrintCraft*` + `Tests/PrintCraft*Tests`)** tại gốc workspace nhằm cho phép chạy kiểm thử TDD siêu nhanh bằng `swift test` trên CLI cho toàn bộ lõi nghiệp vụ (Core, Shop, 2DEngine, AI, 3DBridge) trước khi đóng gói thành macOS `.app` qua Xcode/`xcodebuild`.

## Complexity Tracking

*Không có vi phạm Hiến pháp. Toàn bộ 6 module đều bám sát Nguyên lý II (tách ranh giới rõ theo trách nhiệm thực tế giữa lưu trữ, nghiệp vụ tiệm, đồ họa 2D/in ấn, AI cục bộ, seam 3D và UI) để phục vụ lộ trình 3 giai đoạn mà không phát sinh tầng trừu tượng thừa.*
