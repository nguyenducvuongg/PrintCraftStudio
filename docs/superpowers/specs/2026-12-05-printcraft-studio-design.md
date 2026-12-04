# PrintCraft Studio — Tài Liệu Thiết Kế Kiến Trúc Tổng Thể (Master Design Document)

**Ngày tạo**: 2026-12-05  
**Sản phẩm**: **PrintCraft Studio** (`com.printcraft.studio`)  
**Nền tảng đích**: macOS 15.0+ Apple Silicon (`arm64`), tối ưu cho **MacBook Pro Apple M4 Pro (24 GB Unified Memory, 460 GB SSD)**  
**Đặc tả chi tiết Giai đoạn 1**: [specs/001-unified-studio-2d-mvp/spec.md](file:///Users/nguyenducvuong/Documents/2-3D_printer_project/specs/001-unified-studio-2d-mvp/spec.md)  
**Hiến pháp dự án**: [.specify/memory/constitution.md](file:///Users/nguyenducvuong/Documents/2-3D_printer_project/.specify/memory/constitution.md)  
**Lộ trình phát triển (Roadmap 4 Giai đoạn)**: [docs/ROADMAP.md](file:///Users/nguyenducvuong/Documents/2-3D_printer_project/docs/ROADMAP.md)

---

## 1. Mục Đích & Lý Do Xây Dựng (Intent & The Why)

Các tiệm in ảnh thương mại hiện đại đang mở rộng thêm dịch vụ in mô hình 3D / tượng chibi kỷ niệm (từ ảnh chụp hoặc mô tả khách hàng). Thực tế vận hành gặp ba điểm nghẽn lớn:
1. **Phân mảnh công cụ**: Nhân viên quầy phải mở rời rạc Photoshop/phần mềm dàn ảnh, trình đọc PDF, công cụ AI upscale online, phần mềm in ấn riêng và phần mềm cắt ghép 3D riêng — mất nhiều giờ xử lý đơn lớn (1.000 ảnh kỷ yếu) và hay sai cỡ/lệch màu.
2. **Thất thoát & lãng phí vật tư**: Dàn đơn nhỏ rải rác gây phí >23% diện tích giấy ảnh; tính giá bậc thang thủ công và theo dõi công nợ dễ nhầm lẫn khi đông khách.
3. **Nhu cầu hợp nhất một ứng dụng duy nhất chạy cục bộ trên MacBook Pro M4 Pro**: Bảo mật tuyệt đối ảnh khách hàng (Local-first), tận dụng băng thông Unified Memory và Apple Neural Engine/MLX/Metal, dùng chung một sổ khách hàng CRM, một bảng Kanban và một bộ máy tính giá cho cả **In Ảnh 2D** lẫn **Mô Hình 3D**.

---

## 2. Mục Tiêu, Phi Mục Tiêu & Phản Mục Tiêu (Goals, Non-Goals, Anti-Goals)

### Goals (Mục tiêu bắt buộc)
- Hợp nhất **Shop Ops Core** (CRM, Kanban, Bảng giá, Preset, Máy in & Màu, Model Hub) + **2D Photo Print Studio** + **Gemini Creative & 3D Studio** + **3D Print Prep** trong **một ứng dụng macOS bản địa duy nhất**.
- Hoàn thiện chạy thực tế **Giai đoạn 1 (Shop Ops Core + 2D Photo Print Studio)** trước: đáp ứng 100% đặc tả `dac-ta-ung-dung-in-anh.md` + khổ khung ảnh & khổ giấy tùy biến kèm **đường cắt tay tối ưu** + giao diện chuẩn **Apple HIG (Light/Dark Mode giữ nền giấy trắng 1:1, Tiếng Việt mặc định ưu tiên / Tiếng Anh)** + làm nét AI hai mức (gồm **SeedVR2**).
- Tối ưu sâu cho **MacBook Pro M4 Pro** (24 GB RAM / SSD 460 GB / pin & nhiệt độ) ở mọi giai đoạn: Zero-BLOB SQLite, Security-Scoped Bookmarks, APFS CoW, Auto-Purge đơn đã giao, `MemoryArbiter` giữ đỉnh RAM an toàn và `MacBookResourceMonitor` tự giảm tải nền khi máy nóng hoặc chạy Low Power Mode.
- Trong **Giai đoạn 2**: kế thừa 100% tính năng & luồng quy trình từ repo `form3d` (viết lại sạch, khắc phục triệt để lỗ hổng `CORS *`, arbitrary binary path và path traversal) và bổ sung **AI Creative Studio kết nối Gemini (qua gói Google One AI Pro / `agy` CLI hoặc API Key trong macOS Keychain)** giúp tạo ảnh, chỉnh sửa & chuyển đổi phong cách tối ưu cho cả in ảnh 2D lẫn dựng 3D.

### Non-Goals (Không thuộc phạm vi)
- Không hỗ trợ Windows, Linux hay iPad/iOS trong bản kiến trúc này (tập trung 100% tối ưu macOS + Apple Silicon).
- Không đồng bộ đa chi nhánh qua cloud server bắt buộc ở Giai đoạn 1 (chỉ xuất backup `.zip` hoặc lưu bản sao sang iCloud Drive).
- Không cố nhồi hoàn thiện dựng 3D hay tách part/khớp/chốt ngay trong Giai đoạn 1 trước khi 2D Studio chạy ổn định.

### Anti-Goals (Những thất bại cần chủ động né tránh dù code chạy được)
- **Phình bộ cài & chiếm SSD**: Đóng gói sẵn 10–15 GB trọng số AI (`SeedVR2`, `Hunyuan3D`, `TRELLIS`) vào file `.dmg` khiến máy không cài nổi hoặc đầy ổ 460 GB.
- **Nhân bản rác ảnh khách**: Copy nguyên 1.000 ảnh gốc mỗi lần tạo đơn vào `Application Support` gây tràn SSD nhanh chóng.
- **Treo quầy bán hàng vì AI nặng**: Nạp song song `SeedVR2-7B` và model 3D làm macOS swap/OOM trên 24 GB RAM, làm đơ thao tác thu ngân/in 2D.
- **Giả lập tiến độ hoặc để lỗ hổng bảo mật**: Sao chép nguyên backend `form3d` vốn bị `CAUTION` hoặc gắn nút tách part giả khi chưa tích hợp nhân `Manifold`.

---

## 3. Ràng Buộc Kỹ Thuật (Constraints)

- **Phần cứng mục tiêu**: Apple Silicon `arm64` (**MacBook Pro M4 Pro, 24 GB Unified Memory, 460 GB SSD**; ngưỡng an toàn cho AI <= `17.5 GB`, ứng dụng nền `<= 150 MB`, Gemini Creative `< 50 MB`, hỗ trợ giảm luồng khi `ProcessInfo.thermalState` cao hoặc bật tiết kiệm pin).
- **Môi trường hệ điều hành**: macOS 15.0+ (xác minh trên macOS 27.3, Xcode Swift 6.4.2, `uv`, Python 3.13, Node.js).
- **Trải nghiệm Apple HIG & Ngôn ngữ**: Giao diện `NavigationSplitView` + `.inspector` hỗ trợ **Light/Dark/System Mode** (tờ giấy 1:1 luôn giữ nền trắng `#FFFFFF` kể cả trong Dark Mode) và song ngữ **Tiếng Việt (mặc định ưu tiên) / Tiếng Anh** qua `Localizable.xcstrings`.
- **Ngưỡng vận hành 2D**: Dàn và xuất PDF 1.000 ảnh 6×9 cm → 112 tờ A4 trong `<= 120 giây` với đỉnh RAM `< 600 MB`; sai số kích thước vật lý `<= 0.1 mm`; hiệu suất giấy `Multi-size` đạt `76%–91%` ngay cả khi ưu tiên hành lang cắt tay thẳng (`manualCutOptimization`).
- **Bảo mật & Quyền riêng tư AI**: Không `CORS *`, không tự cào cookie trình duyệt; whitelist regex `^ord_[a-zA-Z0-9_-]{8,40}$` / `^proj_[0-9]{4}$`; bắt buộc kiểm tra SHA-256 khi tải trọng số từ Model Hub; Gemini kết nối hợp chuẩn qua `agy` CLI (chọn cục bộ bằng `NSOpenPanel` dùng quota Google One AI Pro) hoặc Gemini API Key lưu trong **macOS Keychain** với cổng xác nhận opt-in trước khi gửi ảnh khách hàng.

---

## 4. Các Phương Án Kiến Trúc Đã Đánh Giá (Approaches)

| Phương án | Cách triển khai | Đánh đổi (Trade-offs) | Kết luận |
|---|---|---|---|
| **1. Swift 6 Native + C++20 `Manifold` + Python `uv` AI 3D Worker (On-Demand)** | Toàn bộ UI (`SwiftUI`/`AppKit`), xử lý ảnh/màu/in (`CoreImage` Metal, `ColorSync`, `PDFKit`, `NSPrintOperation`), DB (`GRDB` SQLite WAL+FTS5), làm nét AI (`Core ML` + `MLX-Swift` `SeedVR2`) viết bằng **Swift 6**. Giai đoạn 3 gọi thẳng C++ `Manifold` qua Swift C++ Interop; Giai đoạn 2 gọi Python `uv` Worker theo yêu cầu cho các model 3D open-source. | Đòi hỏi duy trì một cầu nối IPC (Unix socket) cho Python worker ở Giai đoạn 2 khi chạy model 3D mới ra trên hệ sinh thái PyTorch/MLX Python. Bù lại đạt hiệu năng 2D/ICC/Print 10/10, tốn rất ít RAM nền và tích hợp tự nhiên C++ `Manifold`. | **ĐƯỢC CHỌN ⭐** |
| **2. Rust UI thuần (`gpui`/`iced`) + Python Worker** | Viết UI và engine bằng Rust, tự viết binding sang Apple ColorSync/AppKit/PDFKit/NSPrintOperation. | Gánh nặng bọc FFI Objective-C/Swift rất lớn cho Canvas 1:1, Kanban, Soft Proofing ICC và 3D gizmo; chậm tiến độ gấp 3–4 lần. | Loại bỏ |
| **3. Tauri v2 (Rust + React/Three.js) kế thừa khung `form3d`** | Hợp nhất UI React + backend Python FastAPI mở rộng thêm module 2D. | WebView không hỗ trợ chuẩn gốc ICC Soft Proofing, tốn 500–800 MB RAM nền trên máy 24 GB và vẫn phải gọi cầu nối bản địa cho in thật 1:1. | Loại bỏ |

---

## 5. Thiết Kế Kiến Trúc Theo Lộ Trình 3 Giai Đoạn (Decided Architecture)

### Kiến Trúc Module (`SwiftPM`)
```text
PrintCraftApp (SwiftUI + AppKit + SceneKit/Metal)
 ├── PrintCraft2DEngine  (Layout Solvers, CoreImage Metal, ColorSync, PDFKit, NSPrintOperation)
 ├── PrintCraftShop      (GRDB SQLite WAL+FTS5, CRM, Kanban, Tiered Pricing, Backup & Purge)
 ├── PrintCraftAI        (MemoryArbiter, CoreML Real-ESRGAN/GFPGAN, MLX-Swift SeedVR2, Model Hub)
 ├── PrintCraft3DBridge  (Phase 2: Python uv 3D Worker IPC; Phase 3: C++20 Manifold Swift Interop)
 └── PrintCraftCore      (Domain Models, StoragePaths, Security-Scoped Bookmarks, APFS CoW, IDValidator)
```

### Giai Đoạn 1 (Ưu Tiên Hiện Tại): Shop Ops Core & 2D Photo Print Studio
- **Luồng 2D 4 bước, Khổ tùy biến & Đường cắt tay tối ưu**: Canvas 1:1 thời gian thực (giữ nền giấy trắng `#FFFFFF` ngay cả trong Dark Mode), kéo thả hoán đổi ảnh, 6 chế độ (`grid`, `repeat`, `single`, `multi_size` dùng MaxRects-BSSF + ưu tiên hành lang cắt thẳng guillotine đạt `76–91%`, `collage`, `batch` lượt in nội bộ không tính trùng công nợ kèm `markOriginOrdersPrinted`). Cho phép nhập tự do kích thước khung ảnh & khổ giấy tùy biến (`mm`/`cm`) kèm bộ đường cắt tay tối ưu (`marginTicks` giữ dấu sau nhát cắt đầu, `fullThroughLines` xuyên suốt hai mép tự ngắt khỏi ruột ảnh, `sharedCutLines` khử trùng lặp khi `gap == 0`, `cornerTicks`, nét hai tông `highContrastDualTone`, `straightCutLineCount` và nhãn gọn ngoài lề giấy `showMarginCutLabels`). Hỗ trợ đầy đủ ảnh thẻ 3×4 (49/A4 & 36/A4 & 10 xoay ngang/10×15), Polaroid Mini `54×86 mm` (10/A4 xoay ngang, viền lọt lòng, nút 1 chạm chân dày/viền mỏng) + Polaroid 6×9 (9/A4), Photobooth 4 ô, 50 khung Giáng sinh/lễ hội giữ nguyên tỷ lệ (gồm 8 mẫu chủ đạo), gợi ý tận dụng ô trống tặng khách, và tràn lề tự kẹp trong `min(bleed, gap/2)`.
- **Đồ họa & In ấn**: Crop & Pan đúp chuột, chỉnh sắc độ (`Tự chỉnh`, sáng/tương phản/ấm-lạnh, `Da sáng`, `Trong trẻo`), đồng bộ hàng loạt không phá hủy tệp gốc, cảnh báo `< 200 DPI`, bóc tách PDF thiệp mời vector, xuất PDF streaming 300 DPI (`autoreleasepool`, tùy chọn `sRGB` hoặc `CMYK` ICC, đường cắt hai tông & nhãn lề), in Test Sheet khung chuẩn 15 mm + bù tịnh tiến cứng cân tâm 4 cạnh `(right-left)/2`, `(top-bottom)/2`, ColorSync ICC Soft Proofing và `NSPrintOperation` khóa `scalingFactor = 1.0` + nhắc in thử 1 tờ.
- **UI/UX Chuẩn Apple HIG & Đa Ngôn Ngữ**: `NavigationSplitView` với thanh bên vibrancy, thanh Inspector trượt phải, hỗ trợ chuyển nhanh **Light Mode / Dark Mode / System** và **Tiếng Việt (mặc định ưu tiên) / Tiếng Anh** qua `Localizable.xcstrings`.
- **Làm nét AI 2 mức + `MemoryArbiter` & `MacBookResourceMonitor`**:
  - Mức 1 (Nhanh hàng loạt): `Core ML` (`Real-ESRGAN x2/x4`, `GFPGAN`) trên ANE (`< 1.5 GB` RAM).
  - Mức 2 (Phục hồi chi tiết cao): `MLX-Swift` **`SeedVR2`** (`SeedVR2-3B-mlx-int8` mặc định ~3 GB tải về, tùy chọn `3B-fp16` / `7B-Q4` với VAE tiling bắt buộc), kết hợp **LAB Color Matching** giữ màu gốc và thanh kéo Trước/Sau. `MacBookResourceMonitor` tự hạ ưu tiên nền khi phát hiện pin yếu hoặc nhiệt độ tăng.
- **Database CRM & Tối ưu MacBook**:
  - `~/Library/Application Support/PrintCraftStudio/db/studio.sqlite` (Zero-BLOB, WAL + FTS5, backup xoay vòng 14 ngày qua `sqlite3_backup`, hỗ trợ export `.zip`/iCloud Drive), hỗ trợ tính giá theo từng `OrderPhotoItem.serviceItemId` ở đơn `multi_size`/`mixed`.
  - Security-Scoped Bookmarks + thumbnail cache `~20 KB` ở `~/Library/Caches/PrintCraftStudio/`; hỗ trợ chuyển `projects/` & `models/` sang SSD ngoài; Auto-Purge đơn đã giao (14/30 ngày).

### Giai Đoạn 2 (Tiếp Theo): Gemini Creative Studio (Google One AI Pro) & Kế Thừa 100% `form3d`
- **AI Creative Studio kết nối Gemini (Google One AI Pro / Keychain API Key)**:
  - Kết nối hợp chuẩn qua hai lựa chọn: **Connector A — `agy` CLI** (người dùng chọn file thực thi cục bộ qua `NSOpenPanel`, tận dụng trực tiếp hạn mức gói **Google One AI Pro**) hoặc **Connector B — Gemini API Key** lưu trong **macOS Keychain** (`URLSession` gọi `Nano Banana` / `gemini-2.5-flash-image` / `gemini-3.1-flash-image-preview` / `gemini-3-pro-image-preview`), kèm màn hình xác nhận quyền riêng tư opt-in trước khi ảnh rời Mac. Tiêu tốn `< 50 MB` RAM cục bộ.
  - Hỗ trợ tạo mới, chỉnh sửa và chuyển đổi phong cách tối ưu cho sản phẩm in thật: *Chibi / Vinyl Toy*, *Clay Figurine ánh sáng phẳng*, *Tượng bán thân*, *Chuyển 1 ảnh đơn thành 2×2 Orthographic Turnaround Sheet nền trắng*, *Dọn phông ảnh thẻ*, *Mở rộng viền Bleed Outpainting*, *Anime / Tranh màu nước / Studio Portrait* — kết quả đẩy thẳng sang đơn in 2D (tùy chọn qua `SeedVR2` đạt 300 DPI) hoặc sang Xưởng 3D.
- **Kế thừa 100% quy trình & tính năng `form3d` (Viết lại sạch & Bảo mật)**:
  - **Studio Mode 5 bước**: Bước 1 tối ưu prompt 4 góc (`step1_image_prompt.schema.json`) → Bước 2 tạo 2×2 turnaround `1024×1024` → Bước 3 tách 4 ô `512×512` & xóa nền (`rembg`/BiRefNet + dọn alpha component) → Bước 4 kiểm tra multimodal 4 góc & thông số 3D (`step4_3d_config.schema.json`) → Bước 5 dựng mesh đa góc & hậu kỳ chuẩn in (`Y-up -> Z-up`, đặt đáy `Z = 0`, scale mm, Taubin smooth, `.stl`/`.glb`/clay 2×2/`manifest.json`).
  - **Lite Mode 4 bước BYO-Image**: Prompt Builder VN/EN + bảng DO/DON'T + Cute Robot Demo & Replay Mode → Tự phân tích CV tìm rãnh cắt (`gutter valley`) + Interactive Crosshair kéo thả trên SwiftUI/Metal `Canvas` + trim margin + chuẩn hóa chiều cao/đường chân → Kéo thả hoán đổi 4 ô + Quick Swap L/R + thanh chỉnh siêu tham số → Dựng 3D cục bộ.
  - **Quản trị Job & 3D Viewport**: Job nền độc lập không mất tiến trình khi đổi tab sang 2D, phục hồi `from_step..to_step`, Project Drawer `proj_XXXX`, và trình xem 3D **Metal/SceneKit 120Hz** hỗ trợ `Orbit`, đồng bộ góc camera 2D↔3D (`Front/Left/Back/Right`), chế độ shading `Studio`/`Clay`/`Wireframe`, plinth grid thích ứng Light/Dark Mode, tích hợp vào chung `PrintOrder` (`orderKind = .model3D`), `Customer` và `ServiceItem` (`perHeightMm` / `perVolumeCm3`).
- *Quyết định đề xuất đầu ra in 3D*: Mặc định xuất **hình học đơn sắc watertight `.stl` / `.3mf` không texture** cho FDM/Resin (tiết kiệm 4–6 GB RAM trên 24 GB M4 Pro), `.glb` có màu dùng để xem trước; hỗ trợ giữ vật liệu/texture đa màu qua `Manifold` `numProp` + `lib3mf` để sang Giai đoạn 3.5.
- **Python `uv` AI 3D Worker (On-Demand)**: Chỉ khởi chạy qua Unix Domain Socket (`0600`) khi người dùng bấm dựng 3D, đi qua `MemoryArbiter` (tự xả `SeedVR2` trước khi chạy), tự tắt tiến trình sau 60s rỗi để trả sạch Unified Memory.
- **Danh mục Model 3D Open-Source tối ưu Apple Silicon (tải tùy chọn, kiểm tra SHA-256)**: `Hunyuan3D-2mini-Turbo` (mặc định khuyên dùng), `Hunyuan3D-2mv-Turbo` (4 góc từ sheet 2×2), `TripoSR` (dựng nháp siêu tốc), `TripoSG`, `Pixal3D-MLX` (Apple MLX thuần), `TRELLIS` 512³ (nâng cao trên 24 GB), `BiRefNet`/`u2net` tách nền, và tùy chọn **Remote Colab Worker** *(quyết định đề xuất: tắt mặc định, có màn hình xác nhận quyền riêng tư mỗi phiên, dùng script worker đi kèm kết nối qua HTTPS TLS Cloudflare Tunnel hoặc SSH tunnel với **Bearer token 256-bit ngẫu nhiên theo phiên**, không mở `CORS *`)*.

### Giai Đoạn 3 (Làm Sau Cùng): 3D Print Prep (`Manifold` C++20 Interop)
- Tích hợp tĩnh **C++20 `Manifold`** trực tiếp vào Swift 6 qua C++ Interop (không cần Python).
- *Quyết định đề xuất về ngữ nghĩa hình học (tái xác nhận khi mở đặc tả Giai đoạn 3)*:
  - **Cắt part theo mặt phẳng hoặc hộp chọn vùng cục bộ (`CutRegion.scopedBoundingBox`)**: Cắt giới hạn trong khối chọn cục bộ để cắt tay/chân nhô ra mà không xẻ đôi thân chính; đầu ra bảo đảm watertight 100% (trước `Manifold` có bước dọn component + remesh voxel/SDF cục bộ cho mesh AI bị tự giao cắt; tính năng làm rỗng & lỗ thoát nhựa Resin để Giai đoạn 3.5).
  - **Tạo chốt lắp ráp âm-dương (`cylindricalPeg`, `squareKey`, `dovetail`)**: `clearanceToleranceMm` định nghĩa là **khe hở hướng kính mỗi bên** (mặc định `0.20 mm` radial FDM, `0.10 mm` radial Resin). Khi `exportPinsSeparatelyFlat = true`, cả hai mặt cắt đều khoét lỗ âm và chốt rời được xuất nằm ngang ở `Z = 0` để in bền lớp layer.
  - **Kiểm tra độ dày thành (`< 1.2 mm` FDM / `< 1.0 mm` Resin)**: Tự động thu nhỏ bán kính chốt tối đa xuống đường kính `3.0 mm`; nếu vẫn vi phạm thành mỏng, **chặn đặt chốt tại điểm đó và hiện cảnh báo đỏ** buộc dời vị trí hoặc bỏ chốt (không làm thủng vỏ mô hình).
  - **Tạo khớp cử động bán tự động (`ballAndSocket`, `snapHinge`)**: Thực thi cắt cục bộ + khoét hốc khớp thành một thao tác nguyên tử tại vị trí mặt cắt người dùng đặt trên mesh.

---

## 6. Những Điểm Để Lại Cho Người Triển Khai (What Is Left To The Builder)

- **Thứ tự và chi tiết token giao diện SwiftUI cụ thể** (padding, màu sắc Light/Dark macOS theo HIG, biểu tượng SF Symbols) trong phạm vi giữ nguyên luồng 4 bước, canvas 1:1 và các thành phần bắt buộc trong `spec.md`.
- **Tinh chỉnh heuristic sắp xếp dải guillotine** bên trong `MultiSizeMaxRectsSolver` miễn đáp ứng chặt ràng buộc `paperUtilizationPercent` trong dải `76%–91%` và sai số `<= 0.1 mm`.
- **Chi tiết hàm migration nội bộ của `GRDB`** (ví dụ tên chỉ mục phụ) miễn bảo toàn 100% lược đồ bảng, trigger FTS5 và dữ liệu seed trong [data-model.md](file:///Users/nguyenducvuong/Documents/2-3D_printer_project/specs/001-unified-studio-2d-mvp/data-model.md).
- **Quy cách sinh tài sản đồ họa vector/PNG cho 42 mẫu khung bổ sung** ngoài 8 mẫu Giáng sinh chủ đạo đã nêu rõ tên và họa tiết trong đặc tả.
