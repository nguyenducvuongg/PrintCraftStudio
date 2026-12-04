# Phase 0 Research & Architectural Decisions: PrintCraft Studio (`001-unified-studio-2d-mvp`)

**Date**: 2026-12-05 | **Target Hardware**: MacBook Pro Apple M4 Pro (24 GB Unified Memory, 460 GB SSD) | **OS**: macOS 15.0+ (`arm64`)

---

## 1. Kiến Trúc Tổng Thể: Swift 6 Native + C++ `Manifold` + Python `uv` AI 3D Worker (On-Demand)

- **Decision**: Chọn **Swift 6.4+ Native (`SwiftUI` + `AppKit` + `Metal`/`SceneKit` + `CoreImage` + `ColorSync` + `PDFKit` + `NSPrintOperation` + `GRDB.swift`)** cho toàn bộ ứng dụng, Shop Ops Core, 2D Photo Print Studio và lớp điều phối AI 2D (`Core ML` + `MLX-Swift`); sử dụng **C++20 `Manifold`** (qua Swift C++ Interop) cho Giai đoạn 3 (tách part, tạo chốt, tách khớp); và tách **Python `uv` AI 3D Worker chạy theo yêu cầu (on-demand)** cho Giai đoạn 2.
- **Rationale**:
  - `ColorSync`, `CoreImage` (Metal), `PDFKit`, `NSPrintOperation` và `CGImageSource` cho phép kiểm soát 1:1 kích thước milimet, tắt hoàn toàn `Shrink-to-fit`, dựng Soft Proofing ICC chuẩn màu màn hình/máy in và stream xuất 1.000 ảnh 6x9 cm thành 112 tờ PDF với mức RAM cực thấp (<600 MB).
  - Giao diện SwiftUI + AppKit (NSPanel/NSViewRepresentable cho canvas kéo thả tốc độ 120Hz) tốn ít RAM nền hơn hẳn WebView/Electron/Tauri (~80–150 MB so với 500–800 MB), chừa tối đa headroom trong 24 GB Unified Memory cho các mô hình AI như `SeedVR2` (2D) và `Hunyuan3D` / `TRELLIS` (3D).
  - Swift 6 hỗ trợ C++ Interop gốc, gọi trực tiếp thư viện `Manifold` ở Giai đoạn 3 mà không cần sidecar Python nặng nề.
- **Alternatives Considered**:
  - *Rust UI thuần (`gpui`/`iced`/`egui`)*: Thiếu hệ sinh thái UI phức tạp (Canvas 1:1, Kanban kéo thả, bảng giá, Soft Proofing ICC, 3D gizmo), vẫn phải tự bind C/Obj-C sang `AppKit`/`ColorSync`/`NSPrintOperation`.
  - *Tauri v2 + React/Three.js*: WebView không tự đọc ICC Soft Proofing gốc của macOS, tiêu thụ RAM nền cao hơn trên máy 24 GB và vẫn cần cầu nối native/Python cho in thật & AI.

---

## 2. Lưu Trữ CRM & Tối Ưu Bộ Nhớ Cục Bộ Trên MacBook Pro (24 GB RAM / 222 GB SSD trống)

- **Decision**: Dùng **SQLite 3 (chế độ WAL + FTS5)** thông qua **`GRDB.swift`** theo nguyên tắc **Zero-BLOB**, lưu tại `~/Library/Application Support/PrintCraftStudio/db/studio.sqlite`. Ảnh 2D mặc định lưu bằng **macOS Security-Scoped Bookmarks** kèm thumbnail HEIC ~20 KB trong `~/Library/Caches/PrintCraftStudio/thumbnails/`. Hỗ trợ APFS Copy-on-Write (`clonefile`) cho phiên bản dự án, sao lưu tự động mỗi ngày (`sqlite3_backup`, giữ 14 bản) và dọn rác tự động đơn đã giao (14/30 ngày).
- **Rationale**:
  - CSDL không chứa dữ liệu nhị phân nên kể cả 50.000 đơn hàng chỉ nặng ~15–40 MB; FTS5 cho phép tìm khách theo tên/SĐT/Zalo/mã đơn trong <10 ms.
  - Kéo thả 1.000 ảnh từ thẻ nhớ/thư mục khách không nhân bản thêm 5–10 GB rác trên SSD; chỉ cần 20 MB thumbnail cache.
  - `Caches/` tự động được macOS loại khỏi Time Machine trong khi `Application Support/.../db/` được bảo vệ sao lưu đầy đủ. Người dùng cũng có thể đổi thư mục `projects/` và `models/` sang SSD ngoài.
- **Alternatives Considered**:
  - *SwiftData / Core Data*: Khó kiểm soát FTS5, WAL pragma thủ công, sao lưu nguyên tử `sqlite3_backup` và khó chia sẻ schema tường minh đa tầng.
  - *Nhúng ảnh vào Bundle/DB*: Gây phình ổ đĩa nhanh chóng khi xử lý đơn kỷ yếu 1.000 ảnh mỗi ngày.

---

## 3. Thuật Toán Dàn Trang 2D & Tối Ưu Tờ In (Grid, Multi-Size Bin Packing, ID 3x4, Polaroid)

- **Decision**: Thiết kế `PrintCraft2DEngine` là module Swift thuần xác định (deterministic, không phụ thuộc UI/DB) với hai bộ giải:
  1. **Uniform Grid & Template Solver**: Tính chính xác lưới hàng/cột theo tọa độ `1 mm = 72.0 / 25.4 pt = 2.834645669 pt`, trừ lề 4 cạnh, khe cắt, bù tràn lề (`bleedMarginMm`), và hỗ trợ tự xoay 90° (`autoRotate`) để xếp tối ưu (ví dụ 30x40 mm trên A4 210x297 mm cho 49 ô [hoặc cấu hình lề hẹp chuẩn xưởng], trên 100x150 mm tự xoay ngang 40x30 mm cho đúng 10 ô = 2 cột × 5 hàng; Polaroid mini vừa 10 ô/A4).
  2. **MaxRects-BSSF + Guillotine Strip Alignment (`multi_size` & `batch`)**: Kết hợp thuật toán MaxRects Best-Short-Side-Fit (thử cả hướng 0° và 90° khi cho phép xoay) với bước tinh chỉnh thẳng hàng cắt dao (guillotine-friendly) nhằm đạt hiệu suất phủ tờ giấy **76%–91%** (giảm giấy thừa xuống **9%–24%**), đồng thời gắn `sourceOrderId` trên từng ô khi ở chế độ `batch`.
- **Rationale**:
  - Thư viện thương mại in ảnh dùng bàn cắt dao xén cơ khí: xếp quá vụn sẽ không đưa dao cắt thẳng được, nên ưu tiên sắp cùng chiều cao theo dải (shelf/strip) khi hiệu suất đạt >= 76% và chuyển sang MaxRects đầy đủ khi cần nhồi khít nhiều cỡ khác nhau.
  - Thuần Swift value types (`struct`) dễ kiểm thử TDD chính xác từng `0.01 mm` và chạy song song không khóa UI.
- **Alternatives Considered**:
  - *Genetic / Simulated Annealing bin packing*: Không ổn định kết quả giữa các lần render và chậm với 1.000 ảnh.

---

## 4. Kết Xuất PDF 300 DPI, Quản Lý Màu ICC Soft Proofing & In Trực Tiếp 1:1

- **Decision**:
  - **Trích xuất PDF thiệp mời**: Dùng `PDFKit` (`PDFDocument` / `PDFPage`) vẽ trực tiếp câu lệnh vector của từng trang PDF vào `CGContext` tại đích ô in (giữ vector sắc nét vô hạn khi xuất PDF, hoặc rasterize đúng 300 DPI ở tỷ lệ thật khi áp dụng bộ lọc màu/crop).
  - **Chỉnh màu & Soft Proofing**: Toàn bộ chỉnh sửa (`Crop & Pan`, `Auto Enhance`, `Brightness`, `Contrast`, `Temperature`, preset `Da sáng` / `Trong trẻo`) xây trên chuỗi `CIFilter` chạy GPU Metal, hoàn toàn không ghi đè tệp ảnh gốc. Khi bật Soft Proofing, dùng `CGColorSpace` từ tệp ICC Profile máy in thông qua `ColorSync` (`CGColorConversionInfo` / `CIColorCube` mô phỏng gamut máy in).
  - **Xuất PDF Streaming (1.000 ảnh <= 2 phút, RAM < 600 MB)**: Tạo `CGContext` PDF (`CGPDFContextCreateWithURL`), lặp từng trang, bao mỗi trang và từng ảnh decode qua `CGImageSourceCreateThumbnailAtIndex` (chỉ decode ở đúng kích thước pixel cần cho 300 DPI, không nạp nguyên ảnh 48 MP vào RAM) bên trong `autoreleasepool { ... }`.
  - **In thẳng 1:1 & Căn lề**: Dùng `NSPrintOperation` với `NSPrintInfo` khóa `scalingFactor = 1.0`, tắt pagination co trang, áp dụng độ dịch `marginCalibrationMm` (`offsetTop/Bottom/Left/Right`) lên gốc tọa độ trang, và cung cấp trang kiểm tra **Test Sheet** có thước đo mm 4 cạnh.
- **Rationale**: Đây là đường dẫn chuẩn của Apple Print & Color architecture, loại bỏ triệt để lỗi co kích thước ảnh thẻ của hộp thoại in mặc định và giữ RAM ổn định dù xuất hàng trăm trang.

---

## 5. Làm Nét Ảnh AI Cục Bộ 2 Mức (Core ML ANE + Native MLX-Swift `SeedVR2`) & Memory Arbiter

- **Decision**: Thiết kế `MemoryArbiter` actor quản lý vòng đời nạp/xả mô hình trên 24 GB Unified Memory với quy tắc **tối đa 01 mô hình AI nặng hoạt động tại một thời điểm**:
  - **Mức 1 — Nhanh hàng loạt (mặc định sẵn sàng):** Core ML (`Real-ESRGAN x2/x4` cho chi tiết chung + `GFPGAN` bảo toàn đường nét khuôn mặt ảnh thẻ) chạy trên Apple Neural Engine (<1.5 GB RAM, ~0.3–1s/ảnh).
  - **Mức 2 — Phục hồi chi tiết cao (`SeedVR2`, tải tùy chọn từ Model Hub):**
    - *Mặc định đề xuất cho M4 Pro 24 GB:* **`SeedVR2-3B` MLX INT8** (`mlx-community/SeedVR2-3B-mlx-int8`, tải ~2.8–3.5 GB, đỉnh RAM ~6–9 GB) chạy qua **MLX-Swift** native.
    - *Tùy chọn chất lượng tối đa:* **`SeedVR2-3B` MLX FP16** (~7.9 GB, đỉnh RAM ~11–14 GB) và **`SeedVR2-7B` (GGUF Q4_K_M / MLX 6-bit)** (~6.8–8 GB, đỉnh RAM ~12–17 GB, bắt buộc bật **VAE Tiling**).
    - Tích hợp **cân bằng màu LAB** so với ảnh gốc sau khi diffusion tái tạo + giao diện kéo **So sánh Trước/Sau** trước khi nhân viên chốt dùng ảnh đã phục hồi.
  - **Bảo mật tải mô hình**: Kiểm tra dung lượng đĩa trống tối thiểu gấp 2x file tải về và xác minh mã băm **SHA-256** trước khi chuyển trạng thái mô hình sang `ready`.
- **Rationale**: Chia 2 mức giải quyết đúng mâu thuẫn tốc độ vs chất lượng ở tiệm in (ảnh thẻ cần giữ đúng mặt thật và cực nhanh; ảnh tải Zalo vỡ hạt hay ảnh kỷ niệm mờ nặng cần sức mạnh phục hồi của SeedVR2). Tự động giải phóng cache MLX (`MLX.GPU.clearCache()` + `unload()` sau 60s idle hoặc khi có yêu cầu model khác) bảo vệ macOS không bị swap trên máy 24 GB.

---

## 6. Giao Diện Chuẩn Bị Cho Giai Đoạn 2 (3D AI) & Giai Đoạn 3 (C++ `Manifold` Tách Part / Khớp / Chốt)

- **Decision**: Trong Giai đoạn 1, `PrintCraftShop` tạo sẵn trường `order_kind` (`photo_2d` | `model_3d` | `mixed`) và bảng mở rộng `Order3DMetadata` (nullable), cùng `PrintCraft3DBridge` chỉ định nghĩa protocol hợp đồng (`Future3DSeamContract.md`) và danh mục Model Hub 3D open-source tối ưu macOS (`Hunyuan3D-2mini-Turbo`, `Hunyuan3D-2mv-Turbo`, `TripoSR`, `TripoSG`, `Pixal3D-MLX`, `TRELLIS` 512³, `BiRefNet`/`u2net`) để hiển thị trung thực ở trạng thái "Sẵn sàng cho Giai đoạn 2/3".
- **Security Hardening vs `form3d`**: Tuyệt đối không mở HTTP API `CORS *`, không giữ API ghi đường dẫn binary tùy ý qua HTTP; khi Giai đoạn 2 kích hoạt Python `uv` worker, giao tiếp bắt buộc đi qua Unix Domain Socket cục bộ hoặc token xác thực ngẫu nhiên theo phiên và kiểm tra regex `proj_[0-9]{4}` / ranh giới đường dẫn.
- **Phase 3 Deferral**: Toàn bộ phần tách part, tách khớp, tạo chốt có dung sai bằng C++20 `Manifold` để ở Giai đoạn 3 (làm sau cùng) theo đúng chỉ đạo của người dùng.
