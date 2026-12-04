# Quickstart & Validation Guide: PrintCraft Studio (Giai Đoạn 1)

**Mục đích**: Bộ kịch bản kiểm chứng đầu-cuối (E2E) chứng minh Giai đoạn 1 đáp ứng mọi tiêu chí đo lường trong `spec.md` trên **MacBook Pro M4 Pro (24 GB Unified Memory, macOS 15+)**.

---

## 1. Điều Kiện Tiên Quyết Môi Trường

- Phần cứng: Mac Apple Silicon (`arm64`), tối thiểu 16 GB RAM (đã cấu hình chuẩn cho M4 Pro 24 GB), trống tối thiểu 15 GB SSD nếu tải thêm `SeedVR2-3B-mlx-int8`.
- Công cụ: Xcode / Swift 6.4+ (`swift --version`), hoặc bản đóng gói `PrintCraft Studio.app`.
- Máy in kiểm thử: Một máy in phun/nhiệt cài sẵn trong `System Settings > Printers & Scanners`, hoặc máy in ảo PDF/CUPS để đo tệp in trực tiếp.

---

## 2. Bộ Kịch Bản Kiểm Chứng (Validation Scenarios)

### Kịch bản V1 — Kiểm Thử Tự Động Toàn Bộ Module Lõi (`swift test`)
- **Lệnh chạy (khi bắt đầu pha triển khai):**
  ```bash
  swift test --parallel
  ```
- **Kết quả kỳ vọng:**
  - `PrintCraftCoreTests`: Security ID regex chặn `../`, path traversal bị từ chối; `AppPreferences` mặc định Tiếng Việt (`vi`) & opt-in cloud (`disabled`); Security-Scoped Bookmark tạo/giải mã thành công; `MemoryArbiter` từ chối nạp đồng thời 2 model AI nặng và tự giải phóng model cũ trước khi nạp model mới; `MacBookResourceMonitor` hạ luồng nền khi nhiệt cao hoặc Low Power Mode.
  - `PrintCraftShopTests`: GRDB WAL + FTS5 tìm khách hàng `< 100 ms` trên tập dữ liệu 2.000 khách; công thức giá bậc thang `In ảnh 10x15` (49 ảnh = `147.000 VNĐ`, 50 ảnh = `125.000 VNĐ`) + phụ phí `Ép plastic` khớp chính xác; đơn `multi_size` tính giá theo từng dịch vụ của ảnh; đơn `batch` nội bộ giữ `totalAmountVnd == 0`; nhân bản đơn cũ giữ nguyên cấu hình; backup SQLite tạo file đọc được; purge đơn đã giao xóa file tạm nhưng giữ nguyên doanh thu/công nợ.
  - `PrintCraft2DEngineTests`:
    - 1.000 ảnh `60×90 mm` trên A4 (`grid`, `margin = 5 mm`, `gap = 3 mm`, `bleed = 1.5 mm`) = **112 tờ A4**, thời gian giải bố cục `< 250 ms`, xuất PDF streaming `< 120s`, đỉnh RAM `< 600 MB`.
    - `multi_size` (5 ảnh 6×9 + 3 ảnh 13×18 + hỗn hợp 10×15/6×9/3×4 trên A4 với `manualCutOptimization = true`): tỷ lệ dùng giấy trong dải **76%–91%** và đếm được `straightCutLineCount` tối ưu cắt tay.
    - Khổ ảnh & khổ giấy tùy biến (vd. `63×88 mm` trên `130×190 mm`): `CutMarksGenerator` sinh đúng vạch `marginTicks` (giữ dấu sau nhát cắt đầu), `fullThroughLines` tự ngắt khỏi ruột ảnh, `sharedCutLines` không vẽ đúp nét khi `gap == 0`.
    - Ảnh thẻ `30×40 mm` trên A4 = **49 ô** (cắt chung mép) & **36 ô** (an toàn), trên 10×15 cm tự xoay ngang = **10 ô**; Polaroid Mini (`54×86 mm`) trên A4 = **10 ô** (`2×5` xoay ngang), Polaroid 6×9 = **9 ô**.
    - Kích thước MediaBox & TrimBox PDF khớp chính xác kích thước mm (`sai số <= 0.1 mm`), tịnh tiến bù lề 4 cạnh `(right-left)/2`, `(top-bottom)/2` không scale bóp méo cỡ, và chuyển đổi CMYK/sRGB theo `outputColorSpace`.
  - `PrintCraftAITests`: Kiểm tra tính DPI cảnh báo `< 200 DPI`, pipeline LAB color preservation không làm lệch độ sáng/màu trung bình vượt ngưỡng cho phép, và kiểm tra SHA-256 chặn file trọng số giả mạo.

### Kịch bản V2 — Thao Tác Quầy In Thực Tế (End-to-End UI)
1. **Onboarding & Tạo đơn 4 bước:** Mở app → xem gợi ý Onboarding → tạo đơn mới gán khách quen → kéo thả thư mục 20 ảnh + 1 tệp PDF thiệp mời 2 trang → xem trước 1:1 cập nhật số tờ & `% lãng phí` → kéo hoán đổi 2 ảnh ngay trên trang xem trước.
2. **Mẫu chuyên biệt & 50 khung mùa vụ:** Chọn mẫu `Ảnh thẻ 3x4` kiểm tra 49 tấm trên A4 và tự xoay 10 tấm khi chuyển `10x15 cm`; chọn `Polaroid Mini` bật/tắt 1 chạm giữa chân dày và viền mỏng; thử đổi kích thước ảnh sau khi áp 1 trong 8 mẫu khung Giáng sinh chủ đạo để kiểm tra khung không bị méo.
3. **Chỉnh ảnh, Cảnh báo mờ & AI SeedVR2:** Đúp chuột Crop & Pan một ảnh; bật `Da sáng` → bấm `Áp dụng hàng loạt` → kiểm tra tệp gốc trên Finder giữ nguyên `mtime` và hash. Chọn ảnh gắn nhãn `Ảnh bị nhắc mờ`, chạy Làm nét AI mức **Nhanh** và mức **SeedVR2-3B-mlx-int8**, kéo thanh trượt Trước/Sau để chốt ảnh nét hơn mà giữ đúng màu da.
4. **Căn lề máy in, ICC & In 1:1:** In Test Sheet căn lề, đo độ lệch thực tế, nhập offset mm → xuất PDF → mở bằng Preview.app bật Inspector đo kích thước vật lý đúng milimet; thử `In thẳng ra máy` xác nhận hộp thoại nhắc in thử 1 tờ và bản in ra thước đo chuẩn `30×40 mm` không bị co cỡ.
5. **Kanban, CRM & Tối ưu SSD:** Chuyển trạng thái đơn trên Kanban sang `Đã in` → lọc `Chưa thu tiền` → ghi nhận thanh toán → bấm `Nhân bản đơn cũ` tạo đơn mới trong `< 30 giây` → vào Cài đặt chạy `Sao lưu DB ngay` và `Dọn tệp tạm đơn đã giao`.
6. **Khổ Tùy Biến, Đường Cắt Tay, Light/Dark Mode & Song Ngữ VI/EN:** Tạo khổ giấy tùy biến (vd. `130×190 mm`) và cỡ ảnh `63×88 mm`, bật từng chế độ đường cắt (`marginTicks`, `fullThroughLines`, `sharedCutLines`) kèm `nhãn lề giấy` xác nhận nét hai tông rõ và không đè ruột ảnh; chuyển đổi **Light Mode ↔ Dark Mode** xác nhận tờ giấy 1:1 luôn giữ nền trắng `#FFFFFF`; chuyển đổi **Tiếng Việt ↔ Tiếng Anh** tức thì (mặc định mở app là Tiếng Việt).
