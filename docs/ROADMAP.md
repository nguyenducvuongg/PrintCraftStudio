# Lộ Trình Phát Triển (Master Roadmap): PrintCraft Studio

**Sản phẩm:** **PrintCraft Studio** (`com.printcraft.studio`)  
**Thiết bị đích & Chuẩn tối ưu bắt buộc:** **MacBook Pro Apple M4 Pro (24 GB Unified Memory, SSD 460 GB, macOS 15+ Apple Silicon `arm64`)**  
**Kiến trúc chốt:** **Swift 6 Native (`SwiftUI` + `AppKit` + `Metal`/`SceneKit` + `CoreImage` + `ColorSync` + `PDFKit` + `NSPrintOperation` + `GRDB` + `Core ML` + `MLX-Swift`) + On-Demand Python `uv` AI 3D Worker (Unix Domain Socket `0600`) + C++20 `Manifold` (Swift C++ Interop — Giai đoạn 3) + Gemini Creative Studio (`agy` CLI dùng gói Google One AI Pro / Keychain Gemini API Key)**  
**Cập nhật:** 2026-12-05

---

## 1. Tầm Nhìn Hợp Nhất & Nguyên Tắc Xuyên Suốt

**PrintCraft Studio** hợp nhất trọn vẹn quy trình **Xưởng In Ảnh Thương Mại 2D** và **Xưởng Tạo & Chuẩn Bị In Mô Hình 3D** vào một ứng dụng macOS bản địa duy nhất:

1. **Hoàn thiện 2D Studio + Shop Ops Core trước (`Phase 1`)**: Dùng ngay cho vận hành tiệm in hàng ngày với độ chính xác hình học `<= 0.1 mm`, dàn 1.000 ảnh 6×9 cm → 112 tờ A4 trong `<= 120s` (đỉnh RAM `< 600 MB`), hỗ trợ **khổ ảnh & khổ giấy tùy biến kèm đường cắt tay tối ưu**, giao diện chuẩn **Apple HIG (Light/Dark Mode, Tiếng Việt mặc định ưu tiên / Tiếng Anh)** và làm nét AI 2 mức (gồm **SeedVR2**).
2. **Mở rộng Creative AI & 100% Luồng 3D từ `form3d` (`Phase 2`)**: Kế thừa đầy đủ 100% tính năng & quy trình từ repo `form3d` (viết lại sạch hoàn toàn, vá mọi lỗ hổng `CORS *`/arbitrary binary/path traversal), tích hợp thêm **AI Image Creative Studio kết nối Gemini (qua gói Google One AI Pro / `agy` CLI hoặc API Key trong macOS Keychain)** giúp tạo ảnh, chỉnh sửa và chuyển đổi phong cách tối ưu cho cả in ảnh 2D lẫn dựng mô hình 3D sạch khối.
3. **Tách Part, Tạo Chốt & Tách Khớp (`Phase 3` — Làm sau cùng)**: Tích hợp tĩnh thư viện hình học **C++20 `Manifold`** trực tiếp trong Swift 6 để cắt part, tạo chốt âm-dương có dung sai và khớp cử động bảo đảm 100% watertight trước khi đưa vào máy in FDM/Resin.
4. **LUÔN LUÔN TỐI ƯU CHO MACBOOK**: Mọi giai đoạn đều phải tuân thủ trần bộ nhớ an toàn trên máy 24 GB (`MemoryArbiter <= 17.5 GB`), bảo vệ SSD 460 GB (Zero-BLOB SQLite, Security-Scoped Bookmarks, APFS CoW, Auto-Purge, hỗ trợ SSD ngoài) và tiết kiệm pin/nhiệt độ chip M4 Pro (`ProcessInfo.thermalState`, Low Power Mode, ngắt tiến trình AI khi rỗi).

---

## 2. Sơ Đồ Lộ Trình 4 Giai Đoạn

```mermaid
flowchart LR
    P1["Phase 1: Shop Ops Core & 2D Studio (5-6 tuan)"] --> P2["Phase 2: Gemini Creative & 100% form3d 3D Studio (5-6 tuan)"]
    P2 --> P3["Phase 3: Manifold Tach Part, Chot & Khop 3D (4-5 tuan)"]
    P3 --> P4["Phase 4: Toi uu sau MacBook, Notarize & Mo rong (2-3 tuan)"]

    subgraph G1 ["P1: Uu tien chay that truoc"]
        M11["M1.1 Core, SQLite Zero-BLOB & MemoryArbiter"]
        M12["M1.2 Layout 6 che do, Kho tuy bien & Duong cat tay toi uu"]
        M13["M1.3 Metal CoreImage, ICC, Streaming PDF & In 1:1"]
        M14["M1.4 Mau 3x4/Polaroid/50 Khung & SeedVR2 AI"]
        M15["M1.5 Apple HIG VI/EN Light/Dark, Kanban/CRM & DMG"]
        M11 --> M12 --> M13 --> M14 --> M15
    end

    subgraph G2 ["P2: Ke thua form3d + Gemini AI Pro"]
        M21["M2.1 Gemini Studio (Google One AI Pro / agy + Keychain)"]
        M22["M2.2 Full form3d 5-Step Studio & 4-Step Lite Mode"]
        M23["M2.3 Apple Silicon 3D Model Hub & uv Worker (0600)"]
        M24["M2.4 SceneKit/Metal 120Hz Viewport & CRM/Gia 3D"]
        M21 --> M22 --> M23 --> M24
    end

    subgraph G3 ["P3: Lam sau cung - In 3D nhieu manh"]
        M31["M3.1 C++20 Manifold Interop & Mesh Healing"]
        M32["M3.2 Cat Plane & Scoped Bounding Box Watertight"]
        M33["M3.3 Chot/Ngam (FDM/Resin) & Kiem tra thanh mong"]
        M34["M3.4 Khop cu dong (Ball/Hinge) & Xep mam in"]
        M31 --> M32 --> M33 --> M34
    end
```

---

## 3. Bảng Tổng Hợp Giai Đoạn, Thời Gian Dự Kiến & Cổng Nghiệm Thu (Exit Gates)

| Giai đoạn | Định danh Feature | Thời lượng dự kiến | Trọng tâm chính | Cổng nghiệm thu bắt buộc (Exit Gate) |
|---|---|---|---|---|
| **Phase 1** *(Hiện tại)* | `001-unified-studio-2d-mvp` | **5–6 tuần** | Shop Ops Core + Trọn vẹn 2D Photo Print Studio + Khổ tùy biến & Đường cắt tay tối ưu + Apple HIG Light/Dark & VI/EN | `swift test` xanh 100%; 1.000 ảnh 6×9 → 112 tờ A4 `<= 120s`, RAM `< 600 MB`; sai số in `<= 0.1 mm`; `Multi-size` `76%–91%`; UI Light/Dark & VI/EN hoạt động mượt; đóng gói `.dmg` `arm64`. |
| **Phase 2** | `002-gemini-creative-and-3d-studio` | **5–6 tuần** | Gemini Creative Studio (Google One AI Pro) + Kế thừa 100% `form3d` (5-step Studio & 4-step Lite Mode) + Apple Silicon 3D Hub + 120Hz Viewport + CRM/Giá 3D | Tạo/sửa/chuyển phong cách ảnh qua Gemini (`agy` / API Key) đưa thẳng vào đơn 2D hoặc dựng 3D; toàn bộ 5 bước Studio & 4 bước Lite Mode chạy sạch qua Unix socket `0600`; `MemoryArbiter` xả `SeedVR2` trước khi nạp model 3D; `0` lỗ hổng `CORS *`/RCE. |
| **Phase 3** *(Sau cùng)* | `003-3d-manifold-print-prep` | **4–5 tuần** | Tách part, tạo chốt âm-dương có dung sai, tách khớp cử động qua C++20 `Manifold` | Xuất 100% mảnh STL/3MF watertight (không hở mặt); chốt in riêng nằm ngang `Z = 0` với khe hở radial `0.20 mm` FDM / `0.10 mm` Resin; chặn đặt chốt xuyên thành mỏng `< 1.2 mm`/`1.0 mm`. |
| **Phase 4** | `004-macbook-polish-and-extensions` | **2–3 tuần** | Tối ưu pin/nhiệt/Metal Instruments, Notarization Apple, mở rộng 3.5+ | Điểm Instruments Energy/Memory/GPU đạt chuẩn trên MacBook dùng pin; bản phát hành `.dmg` được notarized; tùy chọn Resin hollowing/drain holes & `.3mf` đa màu. |

---

## 4. Chi Tiết Từng Giai Đoạn & Tối Ưu Hóa MacBook

### Giai Đoạn 1 (`001-unified-studio-2d-mvp`): Shop Ops Core & Hoàn Thiện 2D Photo Print Studio

- **M1.1 — Nền tảng Core, Lưu trữ Zero-BLOB & Bảo vệ Tài nguyên MacBook (~1 tuần)**
  - Cấu trúc 6 SwiftPM targets (`PrintCraftCore`, `PrintCraftShop`, `PrintCraft2DEngine`, `PrintCraftAI`, `PrintCraft3DBridge`, `PrintCraftApp`) trên Swift 6 strict concurrency.
  - SQLite 3 (`WAL` + `FTS5` via `GRDB.swift`), tuyệt đối **Zero-BLOB**, dùng **Security-Scoped Bookmarks** (~1–2 KB) + thumbnail cache HEIC ~20 KB và APFS `clonefile` CoW.
  - `MemoryArbiter` actor giới hạn `<= 17.5 GB` trên máy 24 GB + `MacBookResourceMonitor` theo dõi `ProcessInfo.thermalState`, `DispatchSource.makeMemoryPressureSource` và `isLowPowerModeEnabled`.
- **M1.2 — Bộ máy Dàn trang 2D, Khổ Tùy Biến & Đường Cắt Tay Tối Ưu (~1.5 tuần)**
  - Đủ 6 chế độ: `grid`, `repeat`, `single`, `multi_size` (MaxRects-BSSF + căn dao xén đạt `76%–91%` diện tích giấy), `collage`, `batch` (lượt gom đơn nội bộ không tính trùng tiền khách).
  - **Khổ khung ảnh & khổ giấy tùy biến hoàn toàn**: hỗ trợ chuẩn `A4`/`A5`/`10x15` và nhập tự do theo **milimet/cm** (kèm lưu Preset/Catalog riêng của xưởng như `120×170 mm`, thẻ Lomo, khung bàn tùy cỡ).
  - **Đường cắt tối ưu cho cắt tay & bàn xén thủ công**:
    - 4 kiểu đường cắt linh hoạt (`CutLineStyle`): `marginTicks` (vạch ngắn ngoài lề không mất dấu sau nhát cắt đầu), `fullThroughLines` (đường mảnh xuyên suốt hai mép tờ in giúp đặt thước/dao cắt tay một đường thẳng, **tự ngắt không vẽ đè lên ruột ảnh**), `sharedCutLines` (gộp 1 đường cắt duy nhất khi `gap == 0` như ảnh thẻ `49/A4`), và `cornerTicks`.
    - Hiển thị **nét hai tông tương phản cao** (`0.6 pt` quầng trắng + `0.25–0.5 pt` nét xám đậm/đen) để nhìn rõ cả trên viền giấy trắng lẫn vùng ảnh tối.
    - Tùy chọn `manualCutOptimization`: trong `multi_size`, thuật toán ưu tiên **hành lang cắt thẳng từ mép đến mép (guillotine corridors)** giúp thợ cắt tay chỉ cần số nhát cắt thẳng tối thiểu (`straightCutLineCount`) mà vẫn đạt `76%–91%` giấy dùng; tùy chọn in nhãn kích thước/mã đơn gọn ở phần lề giấy (`showMarginCutLabels`).
- **M1.3 — Xử lý ảnh Metal, Trích xuất PDF, ColorSync ICC & In thật 1:1 (~1.5 tuần)**
  - Chỉnh ảnh không phá hủy trên Metal `CoreImage` (`Crop & Pan` đúp chuột, `Tự chỉnh`, Sáng/Tương phản/Ấm-Lạnh, `Da sáng`, `Trong trẻo`, đồng bộ hàng loạt, `0%` chạm tệp gốc).
  - Bóc tách vector từng trang PDF thiệp mời qua `PDFKit`; cảnh báo ảnh mờ `< 200 DPI` kèm 3 hướng xử lý nhanh.
  - Streaming PDF 300 DPI (`CGImageSourceCreateThumbnailAtIndex` + `autoreleasepool`, `<= 120s`, `< 600 MB` RAM cho 1.000 ảnh 6×9), tùy chọn `sRGB`/`CMYK` ColorSync ICC Soft Proofing, bù lề cơ học 4 cạnh bằng tịnh tiến cứng cân tâm `(right-left)/2`, `(top-bottom)/2` từ Test Sheet `15 mm`, và `NSPrintOperation` khóa `scalingFactor = 1.0`.
- **M1.4 — Mẫu Chuyên Biệt, 50 Khung Mùa Vụ & Làm Nét AI 2 Mức (`SeedVR2`) (~1 tuần)**
  - Tự động hóa Ảnh thẻ `3×4` (`49/A4` cắt chung mép + `36/A4` an toàn + `10/10x15` xoay ngang), `Polaroid Mini` (`54×86 mm` 10/A4 lọt lòng + nút 1 chạm chân dày/viền mỏng) & `6×9` (`9/A4`), Dải `Photobooth` 4 ảnh, **50 khung Giáng sinh/lễ hội** giữ tỷ lệ (gồm đủ 8 mẫu chủ đạo), và gợi ý chèn ô trống tặng khách.
  - Làm nét AI 2 mức: `Core ML` ANE (`Real-ESRGAN`/`GFPGAN`, `< 1.5 GB`) và `MLX-Swift` **`SeedVR2`** (`3B-int8` mặc định, `3B-fp16`, `7B-q4` ép VAE tiling) kèm **LAB Color Matching** + Model Hub kiểm tra **SHA-256**.
- **M1.5 — Giao diện Apple HIG (Light/Dark + VI/EN), Shop Ops & Đóng gói DMG (~1 tuần)**
  - **UI-UX chuẩn Apple HIG**: `NavigationSplitView` thanh mảnh với sidebar translucent vibrancy, inspector trượt phải (`.inspector`), toolbar chuẩn macOS, hỗ trợ **Light Mode, Dark Mode và Theo Hệ Thống (`System`)**. *Quy tắc đồ họa quan trọng:* ngay cả trong **Dark Mode**, **tờ giấy xem trước 1:1 luôn giữ nền giấy trắng tinh khiết (`#FFFFFF`)** đặt trên bàn làm việc xám than dịu mắt để nhân viên đánh giá màu ảnh và viền trắng chính xác 100%.
  - **Đa ngôn ngữ bản địa (`Localizable.xcstrings`)**: Hỗ trợ **Tiếng Việt (mặc định ưu tiên số 1)** và **Tiếng Anh**, chuyển đổi tức thì trong Cài đặt không cần khởi động lại.
  - Trọn bộ Shop Ops: Onboarding Workflow, Kanban 4 cột + lọc `Chưa thu tiền`, CRM FTS5 `< 100 ms`, **Nhân bản đơn cũ** 1 chạm, Bảng giá bậc thang & phụ phí (`Ép plastic`), Preset, Sao lưu SQLite (`14` bản) & Auto-Purge (`14/30` ngày).

---

### Giai Đoạn 2 (`002-gemini-creative-and-3d-studio`): AI Creative Studio (Gemini / Google One AI Pro) & Kế Thừa 100% `form3d`

- **M2.1 — AI Creative Studio: Tạo Ảnh, Chỉnh Sửa & Chuyển Đổi Phong Cách Kết Nối Gemini (Google One AI Pro)**
  - **Cơ chế kết nối hợp lệ & an toàn tuyệt đối (không thu thập cookie trái phép)**:
    1. **Connector A — Antigravity CLI (`agy`) Bridge *(Tận dụng trực tiếp gói Google One AI Pro của bạn)***: Người dùng chọn tệp nhị phân `agy` qua `NSOpenPanel` một lần (đã đăng nhập tài khoản Google có gói Google One AI Pro). `PrintCraftApp` gọi trực tiếp tiến trình `agy` chuẩn hóa qua Swift `Process` kèm `--output-format json --json-schema ...` (vốn là cơ chế hợp chuẩn mà repo `form3d` sử dụng để gọi Gemini & Nano Banana), hoàn toàn không truyền qua shell trung gian hay mở endpoint HTTP ghi đè binary.
    2. **Connector B — Official Gemini API (`URLSession` REST + macOS Keychain)**: Tùy chọn nhập Gemini API Key cá nhân (lưu mã hóa trong **macOS Keychain**) để gọi trực tiếp các model tạo/sửa ảnh thế hệ mới (`gemini-2.5-flash-image` / `gemini-3.1-flash-image-preview` / `gemini-3-pro-image-preview`) với độ trễ thấp hơn.
    3. **Cổng Kiểm Soát Quyền Riêng Tư (Opt-in Privacy Gate)**: Mọi tính năng gửi ảnh lên Gemini tắt mặc định; lần đầu sử dụng yêu cầu bật xác nhận đồng ý và luôn hiển thị huy hiệu chỉ báo khi ảnh được gửi ra ngoài máy, bảo toàn Nguyên lý Local-First.
    4. **Siêu nhẹ cho MacBook**: Chỉ tiêu tốn `< 50 MB` RAM cục bộ, không làm nóng máy hay chiếm chỗ của `SeedVR2` / model 3D.
  - **Bộ Công Cụ Tạo/Biến Đổi Phong Cách Tối Ưu Cho In Thực Tế (2D & 3D)**:
    - *Phục vụ Dựng & In Mô Hình 3D*: Chuyển ảnh người/vật nuôi/sản phẩm sang phong cách **Chibi / Vinyl Toy** khối tròn chắc chắn (tránh chi tiết mảnh dễ gãy khi in FDM), **Tượng Đất Sét / Clay Figurine** ánh sáng studio phẳng (giảm bóng đổ sai khi AI dựng mesh), **Tượng Bán Thân / Sculpture**, **Biến 1 Ảnh Đơn → Bảng 4 Góc Chính Diện 2×2 (Front/Left/Back/Right Orthographic Turnaround Sheet)** nền trắng sạch sẵn sàng cho bước 3D.
    - *Phục vụ In Ảnh 2D*: Làm sạch/đổi phông nền ảnh thẻ (xanh/trắng đồng đều), mở rộng viền ảnh tự nhiên (`Bleed Outpainting`) để ghép khung/tràn lề mà không cắt mất đầu, chuyển phong cách **Anime / Tranh Sơn Dầu / Màu Nước / Studio Lighting**, và tự động đưa ảnh kết quả vào đơn hàng 2D (tùy chọn chạy thêm `SeedVR2` cục bộ để đạt chuẩn 300 DPI trước khi in).
- **M2.2 — Kế Thừa 100% Tính Năng & Luồng Quy Trình Từ `form3d` (Viết Lại Sạch & Bảo Mật)**
  - **Studio Mode (5 Bước khép kín)**:
    - *Step 1 — Prompt Optimization*: Mở rộng mô tả ngắn thành câu lệnh 4 góc chính diện chuẩn tạo hình 3D qua `agy` + JSON Schema (`step1_image_prompt.schema.json`).
    - *Step 2 — 2×2 Turnaround Sheet Generation*: Sinh bảng `1024×1024` 4 góc nhìn đồng nhất tỷ lệ/ánh sáng.
    - *Step 3 — Quadrant Slicing & Clean*: Tách 4 ô `512×512` (hỗ trợ viền cắt sạch) + tách nền (`rembg`/BiRefNet cục bộ trên Core ML/MPS) + dọn nhiễu alpha từng thành phần liên thông.
    - *Step 4 — Multimodal View Verification & 3D Hyperparameter QA*: Gửi 4 ảnh đã tách nền kèm JSON Schema (`step4_3d_config.schema.json`) để tự động kiểm tra gán đúng góc `Front / Left / Back / Right`, đồng bộ chiều cao nhân vật và đề xuất tham số 3D (`octree_resolution`, `num_inference_steps`, `guidance_scale`, `target_height_mm`, `taubin_smooth_iterations`).
    - *Step 5 — Multi-View 3D Reconstruction & Print Post-Processing*: Dựng lưới 3D → giữ thành phần lớn nhất & làm mịn Taubin → xoay Y-up sang **Z-up** → đặt đáy sát mặt bàn `Z = 0` → thu phóng đúng chiều cao thực tế `mm` → sửa pháp tuyến hướng ngoài → xuất `.stl` (đơn sắc in ngay), `.glb` (xem trước), ảnh clay 2×2 và `manifest.json`.
  - **Lite Mode (4 Bước BYO-Image)**:
    - *Step 1 — Prompt Builder (VN/EN)*: Bộ ghép prompt tiếng Việt & tiếng Anh chuyên dụng (1 chạm sao chép sang Gemini / ChatGPT / Midjourney nếu muốn dùng ngoài) + bảng minh họa trực quan **DO / DON'T** lưới 2×2 + nút nạp mẫu **Cute Robot Demo** & **Replay Mode**.
    - *Step 2 — Tải Sheet, Tự Phân Tích CV & Căn Chéo Tương Tác*: Cài đặt thuật toán tìm rãnh trắng (`analyze_turnaround_sheet` nhận diện tỷ lệ, nền trắng, rãnh ngang/dọc tự động, điểm đồng đều chiều cao) + khung canvas **Interactive Crosshair** kéo thả trực tiếp trục chia dọc/ngang, nút cắt lề tự động (`trim margin`), và bộ chuẩn hóa chiều cao/đường chân đáy đồng nhất 4 góc.
    - *Step 3 — Duyệt 4 Góc & Đổi Vị Trí Nhanh*: Kéo thả hoán đổi giữa 4 ô `Front / Left / Back / Right`, nút 1 chạm **Đảo Trái ↔ Phải (Quick Swap L/R)**, chỉnh thanh trượt siêu tham số 3D.
    - *Step 4 — Dựng 3D Cục Bộ & Kiểm Tra Thực Tế*: Chạy job nền tách biệt (không mất tiến trình khi chuyển sang tab In Ảnh 2D), hỗ trợ chạy lại từng chặng (`from_step..to_step`), quản lý thư mục dự án `proj_XXXX` (được kiểm tra regex chống path traversal).
- **M2.3 — Trung Tâm Model 3D Open-Source Tối Ưu macOS & Python `uv` Worker On-Demand**
  - Worker giao tiếp nội bộ qua **Unix Domain Socket (`0600`)**, qua `MemoryArbiter` (tự xả `SeedVR2` trước khi chạy model 3D) và **tự tắt tiến trình sau 60s rỗi** trả sạch 100% Unified Memory cho MacBook.
  - Hỗ trợ đầy đủ danh mục open-source Apple Silicon (`SHA-256` verified): `Hunyuan3D-2mini-Turbo` (mặc định nhanh), `Hunyuan3D-2mv-Turbo` (4 góc từ sheet 2×2), `TripoSR` (dựng nháp tốc độ cao), `TripoSG`, `Pixal3D-MLX` (thuần Apple MLX), `TRELLIS` 512³, `BiRefNet`/`u2net`, cùng tùy chọn **Remote Colab Worker** (mặc định TẮT, yêu cầu HTTPS TLS + Bearer token 256-bit theo phiên + xác nhận riêng tư mỗi lần bật).
- **M2.4 — Khung Xem 3D 120Hz (Metal/SceneKit) & Hợp Nhất Đơn Hàng 3D**
  - Trình xem 3D mượt 120Hz hỗ trợ `OrbitControls`, đồng bộ camera 4 góc **Front / Left / Back / Right** khớp trực tiếp với 4 ô ảnh 2D, 3 chế độ tô bóng (`Studio`, `Clay`, `Wireframe`), nút tự xoay, lưới bàn in thích ứng Light/Dark Mode và thước đo kích thước mm trực tiếp.
  - Kết nối vào chung bảng `PrintOrder` (`orderKind = .model3D | .mixed`), sổ khách hàng CRM, bảng Kanban và tính giá tự động theo `perHeightMm` / `perVolumeCm3`.

---

### Giai Đoạn 3 (`003-3d-manifold-print-prep` — Làm Sau Cùng): Tách Part, Tạo Chốt & Tách Khớp In 3D

- **M3.1 — Nhân Hình Học C++20 `Manifold` (Swift C++ Interop) & Sửa Lưới AI**
  - Liên kết tĩnh C++20 `Manifold` trực tiếp vào Swift 6 (không cần Python sidecar cho hình học).
  - Bộ tiền xử lý phục hồi lưới AI bị tự giao cắt hoặc không khép kín (dọn thành phần rác + remesh voxel/SDF cục bộ) trước khi đưa vào phép boolean.
- **M3.2 — Cắt Part Trực Quan Theo Mặt Phẳng & Vùng Cục Bộ (`scopedBoundingBox`)**
  - Cho phép đặt mặt phẳng cắt vô hạn hoặc **hộp chọn vùng cục bộ (`scopedBoundingBox`)** để tách riêng cánh tay, đầu hoặc phụ kiện nhô ra mà không xẻ nhầm thân mô hình; bảo đảm 100% mảnh cắt ra khép kín (watertight).
- **M3.3 — Tạo Chốt Lắp Ráp Có Dung Sai & Bảo Vệ Thành Mỏng**
  - 3 loại chốt: `cylindricalPeg` (chốt trụ vát mép), `squareKey` (chốt vuông chống xoay), `dovetail` (ngàm đuôi én).
  - Tham số dung sai hướng kính mỗi bên mặc định **`0.20 mm` (FDM)** / **`0.10 mm` (Resin)**; xuất hai mảnh đều là lỗ âm và **chốt rời nằm ngang ở `Z = 0`** để thớ in chịu lực tối đa.
  - Tự động dò thành mỏng (`< 1.2 mm` FDM / `< 1.0 mm` Resin): thu nhỏ chốt xuống tối thiểu `3.0 mm`; nếu vẫn nguy cơ thủng vỏ, chặn đặt chốt và cảnh báo đỏ.
- **M3.4 — Khớp Cử Động Bán Tự Động & Mâm In Đa Mảnh**
  - Thao tác nguyên tử tạo khớp cầu (`ballAndSocket`) và khớp bản lề (`snapHinge`) tại vùng cắt, kèm bảng xếp các mảnh trên kích thước bàn in chuẩn (220×220 mm FDM / 218×123 mm Resin) trước khi xuất hàng loạt `.stl`/`.3mf`.

---

### Giai Đoạn 4 (`004-macbook-polish-and-extensions`): Tinh Chỉnh MacBook M4 Pro, Notarization & Mở Rộng 3.5+

- **M4.1 — Đo Kiểm Instruments (Metal / Energy / Memory) & Phát Hành Chuẩn Apple**: Tinh chỉnh tốc độ render Canvas/SceneKit ở 120Hz ProMotion mà không hao pin, hỗ trợ ký số & Notarization `.dmg` cho macOS Gatekeeper.
- **M4.2 — Nâng Cao In 3D & Đồng Bộ Tiệm**: Làm rỗng tượng Resin kèm lỗ thoát nhựa (`drain holes`), giữ texture đa màu qua `Manifold` `numProp` + `lib3mf` xuất `.3mf`, và tùy chọn sao lưu/đồng bộ thư viện Preset + DB qua iCloud Drive.

---

## 5. Bảng Đối Chiếu Kế Thừa 100% `form3d` & Cải Tiến Bảo Mật

| Thành phần trong `form3d` | Kế thừa & Nâng cấp trong PrintCraft Studio | Mốc triển khai |
|---|---|---|
| **5-Step Studio Mode** (`step1` JSON Schema → `step2` 2×2 → `step3` slice/rembg → `step4` QA JSON → `step5` Hunyuan3D + Z-up 80 mm post-process) | Giữ nguyên quy trình 5 bước, viết lại bằng Swift Orchestrator + Unix Socket worker `0600` (loại bỏ `server.py` `CORS *` và đường dẫn binary HTTP RCE) | `M2.2` |
| **4-Step Lite Mode** (Prompt Builder + DO/DON'T + Cute Robot Demo + CV gutter analysis + Interactive Crosshair + Height/Baseline normalize + Drag swap & Quick Swap L/R) | Viết lại Interactive Crosshair bằng SwiftUI/Metal `Canvas` 120Hz + chuẩn hóa chiều cao & tách nền trên Apple Silicon MPS/Core ML | `M2.2` |
| **Background Jobs, `from_step..to_step` Resume & Replay Mode** | Tách actor điều phối job chạy nền lưu trạng thái trong SQLite/manifest để chuyển tab sang 2D Studio không bao giờ mất tiến trình | `M2.2` |
| **Project Manager (`proj_XXXX`) & 3D Viewport** (Orbit + Front/Left/Back/Right + Studio/Clay/Wireframe + Light/Dark Plinth Grid) | Viết lại hoàn toàn bằng Metal/SceneKit bản địa (giảm 500 MB RAM so với Three.js WebView), giữ regex `^proj_[0-9]{4}$` chặn path traversal xóa nhầm ổ đĩa | `M2.2` – `M2.4` |
| **AI Prompt/Turnaround qua Antigravity CLI (`agy`)** | Kế thừa dùng `agy` CLI tận dụng gói **Google One AI Pro** (chọn file nhị phân qua `NSOpenPanel`), bổ sung thêm **Gemini API Key** (Keychain) và **Creative Studio tạo/sửa/chuyển phong cách cho cả in 2D & 3D** | `M2.1` |
| **Model Downloader & Hybrid Remote Colab PoC** | Nâng cấp bắt buộc kiểm tra **SHA-256**, quản lý trần RAM bằng `MemoryArbiter`; Colab Worker chuyển sang HTTPS TLS + Bearer token 256-bit ngẫu nhiên + màn hình xác nhận riêng tư | `M1.4` & `M2.3` |

---

## 6. Ma Trận Tối Ưu Hóa MacBook Pro M4 Pro (Bắt Buộc Ở Mọi Giai Đoạn)

| Tài nguyên MacBook Pro M4 Pro | Giới hạn & Cam kết kiến trúc | Cơ chế thực thi trong mã nguồn |
|---|---|---|
| **24 GB Unified Memory** | Ứng dụng nền `<= 150 MB`; Xuất PDF 1.000 ảnh `< 600 MB`; AI nặng tối đa **1 model** (`<= 17.5 GB`); Gemini Creative `< 50 MB` | `MemoryArbiter` actor tự xả model cũ + `MLX.GPU.clearCache()`; `StreamingPdfExporter` decode từng ô bằng `CGImageSourceCreateThumbnailAtIndex` trong `autoreleasepool`; Python 3D Worker tự tắt sau 60s rỗi. |
| **SSD 460 GB (222 GB trống)** | DB `<= 40 MB` kể cả 50.000 đơn; 0% nhân bản file ảnh gốc; trọng số AI không nhét vào `.dmg` | SQLite **Zero-BLOB** + Security-Scoped Bookmarks + HEIC cache ~20 KB; `APFSCoWHelper` (`clonefile`); Auto-Purge đơn đã giao `14/30` ngày; cho phép dời `projects/` & `models/` sang SSD ngoài. |
| **CPU/GPU M4 Pro & Apple Neural Engine** | Xem trước 1:1 & 3D Viewport 120Hz; giải bố cục 1.000 ảnh `< 250 ms` | Toàn bộ chỉnh màu dùng GPU Metal `CIFilter`; làm nét nhanh dùng ANE `Core ML`; làm nét sâu dùng native `MLX-Swift` `SeedVR2`; render 3D dùng `SceneKit`/Metal gốc không qua WebGL. |
| **Nhiệt độ, Pin & Áp lực bộ nhớ** | Không làm nóng máy hay tụt pin khi xử lý nền lúc tiệm dùng pin | `MacBookResourceMonitor` theo dõi `ProcessInfo.thermalState` (`.serious`/`.critical`), `isLowPowerModeEnabled` và `DispatchSource.makeMemoryPressureSource` để tự giảm luồng nền, xả cache không thiết yếu mà vẫn giữ thao tác thu ngân/dàn trang mượt tức thì. |
