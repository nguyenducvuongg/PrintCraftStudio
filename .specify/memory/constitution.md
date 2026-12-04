# PrintCraft Studio Constitution

## Core Principles

### I. Local-First Privacy & macOS Native Excellence

Mọi dữ liệu hình ảnh khách hàng, đơn hàng CRM, tệp PDF thiệp mời và mô hình 3D MUST được xử lý cục bộ trên máy trạm của tiệm mà không phụ thuộc kết nối mạng bắt buộc hay gửi ảnh khách lên dịch vụ đám mây bên ngoài (chỉ kết nối mạng khi người dùng chủ động tải trọng số AI mở, bật worker Colab tùy chọn, hoặc bật cổng xác nhận quyền riêng tư opt-in cho phân hệ Gemini Creative Studio qua gói Google One AI Pro/`agy` CLI hoặc API Key cá nhân). Ứng dụng MUST ưu tiên các framework gốc của Apple trên macOS 15+ Apple Silicon (`Swift 6.4+`, `SwiftUI`, `AppKit`, `CoreImage` Metal, `ColorSync`, `PDFKit`, `NSPrintOperation`, `Metal`/`SceneKit`), tối ưu cho **MacBook Pro Apple M4 Pro (24 GB Unified Memory)**. Giao diện MUST tuân thủ **Apple Human Interface Guidelines (macOS HIG)** hỗ trợ đầy đủ **Light Mode & Dark Mode** (nhưng MUST giữ nền tờ giấy xem trước 1:1 màu trắng tinh khiết `#FFFFFF` để đánh giá chuẩn màu in), đồng thời hỗ trợ đa ngôn ngữ **Tiếng Việt (ưu tiên mặc định) & Tiếng Anh** qua `Localizable.xcstrings`. *Lý do: Đảm bảo tốc độ phản hồi tức thì tại quầy in, quản lý màu ICC chính xác, trải nghiệm chuẩn macOS và bảo mật tuyệt đối dữ liệu khách hàng.*

### II. Strict Modularity & Phased Delivery

Mã nguồn MUST tổ chức thành các module SwiftPM tách biệt ranh giới trách nhiệm rõ ràng: `PrintCraftCore` (model chung, lưu trữ, bookmark, APFS CoW, Memory Arbiter), `PrintCraftShop` (GRDB SQLite CRM, Kanban, bảng giá, preset, sao lưu/dọn rác), `PrintCraft2DEngine` (bin packing, bố cục 2D, trích xuất PDF, render 300 DPI, ColorSync & in thật), `PrintCraftAI` (Core ML `Real-ESRGAN`/`GFPGAN` + MLX-Swift `SeedVR2` + Model Hub), `PrintCraft3DBridge` (cầu nối on-demand tới Python `uv` AI 3D Worker và nhân hình học C++20 `Manifold`), và `PrintCraftApp` (giao diện hợp nhất SwiftUI/AppKit). Phát triển bắt buộc theo 3 giai đoạn: **Giai đoạn 1** hoàn thiện trọn vẹn 2D Photo Print Studio + Shop Ops Core; **Giai đoạn 2** bổ sung 3D Generation Studio & Model Hub; **Giai đoạn 3 (sau cùng)** hoàn thiện tách part, tạo chốt có dung sai và tách khớp qua `Manifold` C++ Interop. *Lý do: Tránh kiến trúc nguyên khối, không để gánh nặng AI 3D làm chậm luồng bán hàng 2D.*

### III. Zero-BLOB Storage & MacBook Memory Discipline

CSDL SQLite 3 (chế độ `WAL` + `FTS5` qua `GRDB.swift`) MUST tuân thủ nguyên tắc Zero-BLOB: tuyệt đối không lưu ảnh nhị phân, PDF, hoặc mesh `.stl`/`.glb` trong CSDL, chỉ lưu metadata, công nợ, cấu hình và tham chiếu. Ảnh đầu vào 2D MUST mặc định lưu qua **macOS Security-Scoped Bookmarks** kèm thumbnail nhẹ (~20 KB) và chỉ sao lưu trọn gói khi người dùng chọn lưu trữ đơn. Phiên bản 3D MUST tận dụng APFS Copy-on-Write (`clonefile`). `MemoryArbiter` MUST đảm bảo tại một thời điểm chỉ nạp tối đa **01 mô hình AI nặng** vào Unified Memory (`SeedVR2` và các model 3D loại trừ lẫn nhau), tự giải phóng bộ nhớ sau thời gian chờ rỗi, và xuất PDF khổ lớn MUST stream từng trang trong `autoreleasepool` với đỉnh RAM < 600 MB cho lô 1.000 ảnh. Mọi tác vụ nặng MUST phản hồi tín hiệu nhiệt độ (`ProcessInfo.thermalState`), áp lực bộ nhớ (`DispatchSource` memory pressure) và chế độ tiết kiệm pin (`isLowPowerModeEnabled`) của MacBook để giảm luồng nền mà không làm treo thao tác quầy in. *Lý do: Bảo vệ SSD 460 GB, tuổi thọ pin/nhiệt độ M4 Pro và trần Unified Memory 24 GB khỏi swap/OOM.*

### IV. Security-by-Design (Hardened Against External Code Risks)

Ứng dụng và mọi tiến trình phụ cục bộ MUST loại bỏ toàn bộ rủi ro đã phát hiện khi kiểm toán mã nguồn tham khảo bên ngoài: không mở `CORS *`, không tồn tại endpoint hoặc API cho phép ghi đè đường dẫn binary thực thi tùy ý qua HTTP, không chạy tác nhân tự động bỏ qua kiểm tra quyền, không bao giờ cào cookie hay vượt qua xác thực trình duyệt, và mọi thao tác đọc/ghi/xóa thư mục dự án hoặc đơn hàng MUST xác thực định danh theo allowlist chặt (`order_...`, `proj_...`) kết hợp kiểm tra ranh giới đường dẫn chuẩn hóa để chống path traversal. Kết nối tới **Gemini Creative Studio** MUST chỉ dùng hai con đường hợp chuẩn: (1) tệp nhị phân `agy` CLI do chính người dùng chọn cục bộ qua `NSOpenPanel` (tận dụng gói Google One AI Pro đã đăng nhập sẵn) gọi trực tiếp qua `Process` không nội suy shell, hoặc (2) Gemini API Key lưu mã hóa trong **macOS Keychain**. Mọi trọng số AI và gói phụ thuộc Python/Swift/C++ tải từ bên ngoài MUST ghim phiên bản hoặc commit SHA cố định và bắt buộc kiểm tra mã băm **SHA-256** trước khi nạp. *Lý do: Ngăn chặn thực thi mã cục bộ trái phép (RCE), rò rỉ thông tin đăng nhập và tấn công chuỗi cung ứng trên máy trạm tiệm in.*

### V. Test-Driven Quality & Physical Print Fidelity

Mọi logic lõi trong `PrintCraftCore`, `PrintCraftShop`, `PrintCraft2DEngine`, `PrintCraftAI` (`MemoryArbiter` & tiền/hậu xử lý màu) và `PrintCraft3DBridge` MUST phát triển theo chu kỳ Red-Green-Refactor TDD. Độ chính xác kích thước in vật lý MUST đạt sai số hình học `<= 0.1 mm` so với cấu hình milimet (mặc định khóa tỷ lệ 1:1, vô hiệu hóa `Fit to Printable Area` / `Shrink Oversized Pages`, hỗ trợ bù sai số cơ học 4 cạnh và tràn lề bleed). *Lý do: Sai lệch nhỏ về kích thước hoặc màu sắc làm hỏng toàn bộ xấp giấy in thương mại và ảnh thẻ.*

### VI. Honest Capability Boundaries & Knowledge Graph Currency

Không được bàn giao các tính năng giả lập (stub/mock) dưới danh nghĩa đã hoạt động: các phân hệ thuộc Giai đoạn 2 và Giai đoạn 3 chưa triển khai trong Giai đoạn 1 MUST hiển thị rõ trạng thái lộ trình hoặc chỉ dừng ở giao diện/hợp đồng seam trung thực. Mọi thay đổi mã nguồn hoặc tài liệu kiến trúc khi `graphify-out/` tồn tại MUST cập nhật lại đồ thị tri thức qua `/Users/nguyenducvuong/.local/bin/graphify update .` để duy trì bản đồ phụ thuộc chính xác. *Lý do: Giữ minh bạch tiến độ và độ tin cậy của kiến trúc hệ thống.*

## Hardware, Storage & Security Standards

- **Nền tảng đích:** macOS 15.0+ (`arm64` Apple Silicon), tối ưu cho chip M4 Pro 24 GB Unified Memory.
- **Cấu trúc lưu trữ chuẩn macOS:**
  - `~/Library/Application Support/PrintCraftStudio/db/studio.sqlite` & `db/backups/` (xoay vòng 14 bản sao lưu mỗi ngày qua `sqlite3_backup`, hỗ trợ xuất `.zip` / iCloud Drive).
  - `~/Library/Application Support/PrintCraftStudio/profiles/` (ICC profiles & bộ 50 khung mẫu theo mùa).
  - `~/Library/Application Support/PrintCraftStudio/projects/{orders_2d,models_3d}/` và `models/` (hỗ trợ người dùng chuyển thư mục lưu ra SSD ngoài).
  - `~/Library/Caches/PrintCraftStudio/{thumbnails,temp_renders,ai_temp}/` (tự loại khỏi Time Machine và hỗ trợ dọn rác theo vòng đời đơn đã giao 14/30 ngày).
- **Chính sách phụ thuộc:** Không sao chép nguyên mã nguồn từ kho tham khảo chưa qua kiểm tra; viết lại sạch hoàn toàn theo hợp đồng trong `specs/` và xác minh SHA-256 cho mọi asset tải về.

## Development Workflow & Quality Gates

- Mọi tính năng mới MUST đi qua quy trình Spec-Kit (`specify` → `plan` → `tasks`) và Superpowers (`design` → `writing-plans` → TDD implementation).
- Trước khi đánh dấu hoàn thành một bước, MUST chạy toàn bộ bộ kiểm thử `swift test` liên quan trên máy thật, kiểm tra kết quả thực tế và đối chiếu tiêu chí đo lường hiệu năng/bộ nhớ (bench 1.000 ảnh `<= 2 phút`, đỉnh RAM xuất PDF `< 600 MB`).
- Mọi thay đổi xuyên module MUST bảo toàn hợp đồng giao diện (`contracts/`) và kiểm tra tác động lên `MemoryArbiter` cũng như schema SQLite migration.

## Governance

Hiến pháp này giữ vai trò quy chuẩn cao nhất cho toàn bộ mã nguồn, thiết kế và kế hoạch của **PrintCraft Studio**, vượt trên mọi thói quen triển khai cục bộ khác. Mọi sửa đổi Hiến pháp MUST cập nhật số phiên bản theo quy tắc Semantic Versioning (`MAJOR`: thay đổi hoặc gỡ bỏ nguyên lý nền tảng không tương thích ngược; `MINOR`: bổ sung nguyên lý mới hoặc mở rộng ràng buộc kỹ thuật; `PATCH`: hiệu đính câu chữ làm rõ nghĩa), ghi rõ ngày sửa đổi theo chuẩn `YYYY-MM-DD`, và kiểm tra tính đồng bộ với các đặc tả trong `specs/` cùng tài liệu thiết kế trong `docs/`. Mọi PR hoặc phiên review mã nguồn MUST đối chiếu tuân thủ 6 nguyên lý cốt lõi trên trước khi hợp nhất vào nhánh `main`.

**Version**: 1.1.0 | **Ratified**: 2026-12-05 | **Last Amended**: 2026-12-05
