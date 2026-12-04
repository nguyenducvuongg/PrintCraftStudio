# Feature Specification: PrintCraft Studio — Ứng Dụng Hợp Nhất Giai Đoạn 1 (Shop Ops Core & 2D Photo Print Studio)

**Feature Branch**: `001-unified-studio-2d-mvp`  
**Created**: 2026-12-05  
**Status**: Draft  
**Input**: Xây dựng ứng dụng máy trạm cục bộ hợp nhất cho xưởng in ảnh thương mại & in mô hình 3D trên máy tính Apple Silicon, ưu tiên hoàn thiện trọn vẹn phân hệ **Vận hành xưởng (Shop Ops Core)** và **Xưởng In Ảnh 2D (2D Photo Print Studio)** theo tài liệu đặc tả nghiệp vụ `dac-ta-ung-dung-in-anh.md`, đồng thời chuẩn bị khung hợp nhất cho phân hệ Tạo mô hình 3D (Giai đoạn 2) và Tách part/khớp/chốt in 3D (Giai đoạn 3).

---

## Phạm Vi & Lộ Trình Hợp Nhất

- **Trong phạm vi Giai đoạn 1 (`001-unified-studio-2d-mvp`):**
  1. Khung làm việc hợp nhất gồm vùng điều hướng tách biệt cho **Xưởng Ảnh 2D**, **Quản lý Đơn & Khách hàng (Kanban/CRM/Bảng giá/Preset)**, **Cấu hình Máy in & Màu sắc**, và **Trung tâm Tải Mô hình AI Mở (Model Hub)** sẵn sàng mở rộng.
  2. Toàn bộ năng lực dàn trang, xử lý ảnh, cảnh báo mờ, làm nét AI (hai mức: nhanh hàng loạt & phục hồi chi tiết cao SeedVR2), trích xuất PDF, xuất PDF 300 DPI, in thẳng ra máy in thật, căn lề cơ học và quản lý màu theo hồ sơ thiết bị.
  3. Hệ thống lưu trữ dữ liệu cục bộ tối ưu dung lượng ổ đĩa (tham chiếu tệp gốc không nhân bản hàng loạt, dọn tệp tạm theo vòng đời đơn, sao lưu định kỳ sổ khách hàng/công nợ) và quản lý giới hạn bộ nhớ cho máy tính cá nhân cấu hình tiêu chuẩn xưởng.
- **Ngoài phạm vi Giai đoạn 1 (để dành Giai đoạn 2 & 3 theo [Lộ trình phát triển](../../docs/ROADMAP.md)):**
  - **Giai đoạn 2:** Phân hệ Sáng tạo Ảnh AI (tạo ảnh, chỉnh sửa & chuyển đổi phong cách tối ưu cho in 2D/3D kết nối Gemini qua gói Google One AI Pro hoặc khóa API cá nhân) và kế thừa trọn vẹn quy trình 3D của `form3d` (Studio 5 bước, Lite 4 bước có căn vạch kéo thả/chuẩn hóa chiều cao/hoán đổi 4 góc, nền Job tách biệt, dự án & khung xem 3D tương tác, hệ mô hình 3D mở).
  - **Giai đoạn 3 (làm sau cùng):** Tách part, tách khớp cử động và tạo chốt lắp ráp có dung sai cho mô hình 3D.

---

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Luồng Dàn Trang 4 Bước, Tiếp Nhận Đa Nguồn & Xem Trước Tương Tác 1:1 (Priority: P1)

Nhân viên quầy in ảnh mở ứng dụng, đi theo luồng tác vụ chuẩn 4 bước (Khởi tạo đơn hàng → Tiếp nhận dữ liệu → Cấu hình thông số in → Dàn tự động & Kết xuất) trên bàn làm việc đồ họa trực quan hiển thị khổ giấy tỷ lệ 1:1, kéo thả trực tiếp từng ảnh, cả thư mục ảnh hoặc tệp PDF, xem ngay số tờ giấy/tỷ lệ giấy thừa/cảnh báo độ phân giải và kéo thả hoán đổi vị trí ảnh trên trang xem trước.

**Why this priority**: Đây là khung xương thao tác hàng ngày tại quầy in. Nếu luồng 4 bước và khung xem trước 1:1 không mượt và tức thì, toàn bộ năng lực dàn trang phía sau không thể phục vụ khách vãng lai tại quầy.

**Independent Test**: Có thể kiểm thử độc lập bằng cách tạo một đơn hàng mới từ màn hình chính, kéo thả một thư mục 24 ảnh cùng 1 tệp PDF 2 trang, chỉnh thông số khổ giấy và kéo thả hoán đổi 2 ảnh trên trang xem trước để xác nhận bố cục và chỉ số trang cập nhật tức thì.

**Acceptance Scenarios**:

1. **Given** nhân viên mới mở ứng dụng lần đầu, **When** bật chế độ hướng dẫn làm quen (Onboarding Workflow), **Then** hệ thống hiển thị các gợi ý phím tắt, vùng kéo thả và minh họa trực quan các chế độ dàn trang ngay trên màn làm việc để thao tác được trong vài phút.
2. **Given** màn làm việc đang ở Bước 1, **When** nhân viên khởi tạo đơn mới theo mã đơn, chọn dịch vụ cài sẵn, chọn mẫu (Template) hoặc chọn khách quen từ danh bạ, **Then** thông số mặc định và liên kết khách hàng được nạp sẵn sang Bước 2.
3. **Given** đơn hàng đã được mở, **When** nhân viên kéo thả hỗn hợp ảnh đơn lẻ, thư mục chứa nhiều ảnh và tệp PDF nhiều trang vào đơn, **Then** hệ thống tiếp nhận toàn bộ danh sách đối tượng in mà không nhân bản hàng loạt tệp ảnh gốc vào thư mục dự án (trừ khi người dùng bật tùy chọn lưu trữ trọn bộ).
4. **Given** trang in đang hiển thị ở khung xem trước tỷ lệ 1:1 với lề, vùng an toàn và vạch cắt, **When** nhân viên thay đổi khổ giấy, kích thước ảnh, kiểu viền hoặc kéo thả hoán đổi vị trí giữa hai ảnh trên tờ in, **Then** bố cục, tổng số ảnh, tổng số tờ giấy và phần trăm diện tích giấy trắng bị lãng phí được tính lại tức thì.

---

### User Story 2 - Dàn Trang Tự Động 6 Chế Độ, Tối Ưu Tờ In Nhiều Khổ & Xử Lý Lô 1.000 Ảnh (Priority: P1)

Nhân viên chọn một trong 6 chế độ bố cục (`Grid`, `Repeat`, `Single`, `Multi-size`, `Collage`, `Batch`) cùng cấu hình milimet chính xác (khổ giấy chuẩn hoặc khổ tùy biến xưởng, viền dày kiểu polaroid/viền mỏng/không viền, bo 4 góc theo bán kính mm, khe cắt, lề trang và tràn lề) để sắp đặt cả đơn hàng nhỏ ghép nhiều cỡ lẫn các đơn kỷ yếu lên tới 1.000 ảnh 6x9 cm mà không tốn hàng giờ căn thủ công và giảm tối đa giấy bỏ phí.

**Why this priority**: Bài toán cốt lõi giúp tiệm in tiết kiệm 4–5 giờ lao động mùa cao điểm và hạ tỷ lệ giấy trắng thừa từ >23% xuống 9–24% theo đúng mục tiêu thương mại của đặc tả.

**Independent Test**: Có thể kiểm thử độc lập bằng hai kịch bản: (a) nạp 1.000 ảnh 6x9 cm ở chế độ `Grid` trên giấy A4 kèm vạch cắt và đo thời gian tới khi hoàn tất xuất PDF; (b) nạp hỗn hợp 5 ảnh 6x9 cm + 3 ảnh 13x18 cm (hoặc 10x15 + 6x9 + 3x4) ở chế độ `Multi-size` trên A4 và đo tỷ lệ diện tích sử dụng hữu ích.

**Acceptance Scenarios**:

1. **Given** nhân viên kéo thả 1.000 tấm ảnh kích thước 6x9 cm vào chế độ `Grid` trên khổ giấy A4 kèm vạch cắt, **When** chạy dàn tự động và xuất PDF, **Then** hệ thống phân bổ toàn bộ 1.000 ảnh vào đúng **112 tờ A4** và hoàn tất kết xuất tệp PDF trong vòng **<= 2 phút**.
2. **Given** đơn hàng hỗn hợp nhiều kích thước (ví dụ 5 ảnh 6x9 cm và 3 ảnh 13x18 cm, hoặc 10x15 cm + 6x9 cm + ảnh thẻ) ở chế độ `Multi-size` trên A4/khổ tùy biến, **When** chạy thuật toán dồn khổ, **Then** diện tích sử dụng hữu ích của tờ giấy đạt từ **76% đến 91%** (tương ứng tỷ lệ lãng phí còn **9% đến 24%**) và từng cỡ ảnh giữ đúng dịch vụ/đơn giá tương ứng.
3. **Given** các đơn hàng cuối ca còn ảnh lẻ dư, **When** nhân viên dùng chế độ `Batch` (Gom đơn), **Then** hệ thống tạo một lượt chạy in nội bộ (không tính trùng tiền công nợ của khách hàng gốc), gom các ảnh dư từ nhiều đơn đang xử lý vào cùng các tờ giấy chung, gắn nhãn nhận diện đơn gốc theo từng ô ảnh để chia hàng sau khi cắt và hỗ trợ đánh dấu các đơn gốc đã in xong.
4. **Given** nhu cầu đặc thù của xưởng (ví dụ khung 63x88 mm hoặc 120x170 mm trên khổ giấy 130x190 mm hoặc A4, thẻ bo góc lomo card, lề an toàn dao xén), **When** nhân viên nhập kích thước khung ảnh và khổ giấy tùy biến theo mm, chỉnh bán kính bo góc (`cornerRadiusMm`), khe cắt (`gapBetweenPhotosMm`), lề (`marginMm`) và tràn lề (`bleedMarginMm`), **Then** toàn bộ hình học khung và dấu cắt tự cập nhật chính xác theo đơn vị milimet (tràn lề tự giới hạn trong `khe / 2` để hai ảnh kề nhau không đè lấn nhau) và cho phép lưu lại vào danh mục khổ riêng của xưởng.
5. **Given** nhân viên cần cắt ảnh thủ công bằng thước/dao rọc giấy hoặc bàn xén tay, **When** bật tùy chọn tối ưu cắt tay và chọn kiểu đường cắt (vạch căn ngoài lề giữ nguyên dấu sau nhát cắt đầu, đường thẳng xuyên suốt hai mép giấy không đè ruột ảnh, đường cắt chung khi khe = 0, hoặc vạch góc hai tông tương phản cao) kèm nhãn lề giấy, **Then** hệ thống ưu tiên sắp dải thẳng hàng từ mép này sang mép kia để giảm số nhát cắt thẳng tối thiểu trên mỗi tờ (vẫn giữ tỷ lệ dùng giấy 76%–91% ở chế độ ghép nhiều cỡ), hiển thị nét cắt sắc nét trên mọi nền màu và ghi gọn thông số khổ/mã đơn ngoài lề giấy không chạm vào vùng ảnh.

---

### User Story 3 - Xuất PDF 300 DPI, In Trực Tiếp 1:1, Căn Lề Cơ Học & Quản Lý Màu ICC (Priority: P1)

Nhân viên xuất tệp PDF chất lượng in 300 DPI tích hợp vạch cắt tiêu chuẩn hoặc bấm in thẳng ra máy in vật lý tại quầy mà ảnh thành phẩm đúng kích thước milimet tuyệt đối (không bị thu nhỏ mép bởi hộp thoại in mặc định), nằm đúng tâm nhờ thông số bù sai lệch cơ học 4 cạnh, và hiển thị màu sát với bản in trên giấy qua hồ sơ màu ICC (Soft Proofing).

**Why this priority**: In sai cỡ (ví dụ ảnh thẻ 3x4 bị co thành 2.8x3.8 cm), in lệch mất mép và lệch màu màn hình so với giấy là ba nguyên nhân gây hỏng vật tư và tranh cãi nhiều nhất tại quầy.

**Independent Test**: Có thể kiểm thử độc lập bằng cách: (a) in trang kiểm tra căn lề (Test Sheet), nhập sai lệch bù 4 cạnh (Trên/Dưới/Trái/Phải tính bằng mm) và kiểm tra tọa độ trang PDF xuất ra dịch chuyển đúng mức bù; (b) xuất ảnh thẻ 3x4 cm thành PDF và kiểm tra kích thước hộp vật lý trên trang PDF đúng 30.0 x 40.0 mm với sai số <= 0.1 mm; (c) nạp một hồ sơ màu ICC và bật/tắt Soft Proofing để xác nhận khung xem trước thay đổi mô phỏng dải màu in.

**Acceptance Scenarios**:

1. **Given** người dùng chọn `Dàn & Xuất` PDF, **When** quá trình kết xuất hoàn tất, **Then** hệ thống tạo tệp PDF 300 DPI theo cấu hình không gian màu của máy in (`sRGB` mặc định hoặc `CMYK` khi máy in gán hồ sơ CMYK) có đầy đủ dấu cắt tiêu chuẩn, bo góc và vùng tràn lề ở tỷ lệ 1:1.
2. **Given** máy in vật lý bị lệch cơ học theo 4 cạnh, **When** nhân viên in trang kiểm tra (Test Sheet) có khung tham chiếu cách đều 4 mép giấy 15 mm và nhập sai số đo lệch 4 cạnh (Trên/Dưới/Trái/Phải tính bằng mm) vào cấu hình máy in, **Then** hệ thống tính độ dịch chuyển tịnh tiến cứng cân tâm (không bóp méo tỷ lệ kích thước ảnh 1:1) cho mọi lệnh `In thẳng ra máy`, đồng thời cung cấp tùy chọn áp dụng bù lề khi xuất tệp PDF riêng cho máy in đó.
3. **Given** người dùng chọn `In thẳng ra máy`, **When** hệ thống gửi lệnh sang hàng đợi in của hệ điều hành, **Then** chế độ tự động co trang (`Fit to Printable Area` / `Shrink Oversized Pages`) bị vô hiệu hóa mặc định để giữ nguyên kích thước milimet thực, đồng thời hiển thị nhắc nhở quy tắc in thử 1 tờ mẫu trước khi chạy hàng loạt.
4. **Given** một máy in đã gán tệp hồ sơ màu (ICC Profile) cho cặp máy-mực-giấy, **When** nhân viên bật chế độ Mô phỏng màu in (Soft Proofing), **Then** khung xem trước mô phỏng trực quan sắc độ và độ tương phản bản in thực tế trên giấy đó.

---

### User Story 4 - Tự Động Hóa Mẫu Chuyên Biệt (Ảnh Thẻ 3x4, Polaroid, Photobooth & 50 Khung Theo Mùa) (Priority: P2)

Nhân viên chọn nhanh các mẫu chuyên biệt gồm tự động nhân bản ảnh thẻ 3x4 (49 tấm/A4 hoặc tự xoay ngang 10 tấm/10x15 cm), Polaroid mini (10 tấm/A4, đổi nhanh viền chân dày/viền mỏng 1 chạm), dải Photobooth 4 ảnh dọc, bộ sưu tập 50 khung lễ hội/Giáng sinh giữ nguyên tỷ lệ khi đổi cỡ, và gợi ý tự động chèn ảnh tặng kèm vào các ô trống dư trên tờ in.

**Why this priority**: Các mẫu đóng gói sẵn chiếm tỷ trọng lớn trong doanh thu bán lẻ nhanh và giúp tăng tỷ lệ giữ chân khách vãng lai mà không cần nhân viên có kỹ năng thiết kế đồ họa.

**Independent Test**: Có thể kiểm thử độc lập bằng cách kiểm tra số lượng ô sinh ra cho từng quy cách (3x4 trên A4 = 49 ô, 3x4 trên 10x15 cm = 10 ô xoay ngang, Polaroid mini trên A4 = 10 ô), kiểm tra đủ 50 mẫu khung mùa vụ (có 8 mẫu Giáng sinh chủ đạo đúng mô tả), và kiểm tra khi đổi kích thước ảnh thì khung viền không bị méo tỷ lệ.

**Acceptance Scenarios**:

1. **Given** nhân viên thả 1 ảnh chân dung và chọn mẫu Ảnh thẻ 3x4 (`30.0 × 40.0 mm`), **When** chọn khổ giấy **A4**, **Then** hệ thống cung cấp mẫu tối đa dùng chung vạch cắt mép (`lề ngang 0 mm / khe ngang 0 mm`, chế độ in tràn lề) dàn đúng **49 tấm (7×7)** kèm tùy chọn mẫu có lề an toàn **36 tấm** cho máy không in tràn mép; **When** chuyển sang khổ **10x15 cm**, **Then** hệ thống tự động xoay ngang (`40.0 × 30.0 mm`) với đường cắt chung hàng dọc để xếp vừa **10 tấm (2×5)**.
2. **Given** nhân viên chọn mẫu Polaroid Mini (kích thước thành phẩm chuẩn **54.0 × 86.0 mm**) trên khổ A4, **When** nạp ảnh, **Then** hệ thống tự xoay ngang xếp khít **10 tấm (2×5)** có đầy đủ khe và lề cắt, đồng thời viền Polaroid (`chân dày` / `viền mỏng`) được vẽ lọt lòng bên trong kích thước cắt để không làm sai cỡ, kèm nút 1 chạm chuyển đổi tức thì giữa hai kiểu viền; **When** chọn Dải Photobooth, **Then** hệ thống sắp xếp dải dọc gồm 4 khung ảnh liên tiếp.
3. **Given** nhân viên tạo đơn từ Template hoặc chọn trong bộ sưu tập **50 khung Giáng sinh và lễ hội** (bao gồm 8 mẫu chủ đạo: `Trắng tuyết xanh băng`, `Be cây thông xanh lá nhạt`, `Kem chấm vàng lấp lánh`, `Trắng ô kẻ đỏ mảnh`, `Be sao vàng`, `Trắng kẹo gậy`, `Linen hộp quà kraft`, `Trắng sọc xanh thông`), **When** áp dụng cho toàn bộ tờ in hoặc từng ảnh rồi thay đổi kích thước ảnh thành phẩm, **Then** họa tiết khung vẫn giữ chuẩn tỷ lệ mà không bị bóp méo hoặc vỡ khung.
4. **Given** một lượt dàn trang còn dư 1 hoặc 2 ô trống trên tờ giấy, **When** nhân viên bật hoặc nhận gợi ý "Tận dụng ô trống tặng khách", **Then** hệ thống đề xuất chèn một ảnh nổi bật của khách lồng vào khung chủ đề mùa vụ để in tặng kèm không tốn thêm tờ giấy mới.

---

### User Story 5 - Chỉnh Sửa Không Phá Hủy, Trích Xuất PDF Vector, Cảnh Báo Mờ & Làm Nét AI Cục Bộ (Gồm SeedVR2) (Priority: P2)

Nhân viên bấm đúp chuột vào từng ảnh ngay trên trang dàn để cắt cúp/kéo tâm (Crop & Pan), chỉnh màu nhanh (Tự chỉnh, độ sáng, tương phản, độ ấm/lạnh, mẫu màu `Da sáng` và `Trong trẻo`) và áp dụng hàng loạt cho cả đơn; hệ thống tự cảnh báo ảnh mờ (<200 DPI), bóc tách sắc nét từng trang tệp PDF thiệp mời, và cung cấp bộ làm nét AI cục bộ gồm chế độ nhanh hàng loạt lẫn tùy chọn mô hình phục hồi chi tiết cao **SeedVR2** (kèm thanh trượt so sánh Trước/Sau giữ màu gốc).

**Why this priority**: Giải phóng nhân viên khỏi việc phải bật song song phần mềm đồ họa bên ngoài và xử lý dứt điểm ảnh mờ tải từ Zalo/Facebook — vấn đề phổ biến nhất ở tiệm in ảnh.

**Independent Test**: Có thể kiểm thử độc lập bằng cách: (a) đưa một ảnh 600x800 px vào ô in 10x15 cm để xác nhận cờ cảnh báo `Ảnh bị nhắc mờ` bật khi DPI < 200 kèm đủ 3 hướng xử lý; (b) kéo thả một PDF thiệp mời có chữ nhỏ và kiểm tra trang PDF trích xuất giữ nguyên độ nét ở 300 DPI; (c) chỉnh màu một ảnh rồi bấm đồng bộ hàng loạt, đồng thời xác minh tệp ảnh gốc trên ổ đĩa hoàn toàn không bị ghi đè; (d) chạy làm nét AI trên bản test và kiểm tra thanh kéo Trước/Sau + giải phóng bộ nhớ sau khi hoàn tất.

**Acceptance Scenarios**:

1. **Given** nhân viên bấm đúp chuột vào một ảnh trên trang xem trước, **When** thu phóng, di chuyển khung cắt (`Crop & Pan`) hoặc chỉnh Sáng/Tương phản/Ấm-Lạnh/Tự chỉnh/mẫu `Da sáng`/`Trong trẻo` rồi bấm **Áp dụng hàng loạt**, **Then** mọi ảnh trong đơn nhận thông số màu đồng bộ mà tệp ảnh gốc bên ngoài vẫn giữ nguyên không đổi.
2. **Given** mật độ điểm ảnh tính từ kích thước pixel gốc và kích thước ô in rơi xuống dưới ngưỡng an toàn (mặc định `< 200 DPI`), **When** hệ thống hiển thị ô xem trước, **Then** ảnh được gắn nhãn cảnh báo **Ảnh bị nhắc mờ** kèm 3 hành động gợi ý tức thì: (1) thu nhỏ cỡ in, (2) kích hoạt Làm nét AI, hoặc (3) nhắc yêu cầu khách gửi lại file gốc.
3. **Given** khách hàng gửi thiệp mời dạng PDF, **When** nhân viên kéo thả tệp PDF vào đơn hàng, **Then** từng trang PDF được bóc tách thành đối tượng in độc lập với độ sắc nét chữ và nét vẽ vector chuẩn 300 DPI.
4. **Given** nhân viên mở hộp thoại Làm nét AI cho ảnh mờ/ảnh cũ, **When** chọn mức **Nhanh hàng loạt** (tối ưu ảnh thẻ, giữ nguyên đường nét gốc) hoặc mức **Phục hồi chi tiết cao (SeedVR2)** (đã tải trong Trung tâm Mô hình), **Then** hệ thống xử lý hoàn toàn cục bộ, chỉ chạy một tác vụ AI nặng tại một thời điểm để không gây tràn bộ nhớ máy, hiển thị thanh trượt so sánh Trước/Sau kèm cân bằng màu gốc trước khi chốt dùng bản nét mới.

---

### User Story 6 - Quản Trị Đơn Hàng Kanban, CRM Khách Quen, Bảng Giá Tự Động, Preset & Tối Ưu Bộ Nhớ Cục Bộ (Priority: P2)

Chủ tiệm và nhân viên quầy điều phối toàn bộ đơn trong ngày trên bảng Kanban 4 cột (`Mới`, `Đang làm`, `Đã in`, `Đã giao`), lọc nhanh đơn `Chưa thu tiền`, tra cứu tức thì khách quen theo tên/SĐT/Zalo cùng tổng doanh thu và công nợ, nhân bản đơn cũ chỉ bằng 1 chạm, tự động tính tiền theo bảng giá bậc thang & dịch vụ gia công, lưu/nạp Preset ca làm việc, đồng thời bảo toàn cơ sở dữ liệu gọn nhẹ bằng cơ chế sao lưu tự động và dọn tệp tạm/ảnh cũ định kỳ.

**Why this priority**: Tự động hóa tính tiền và quản lý công nợ giúp loại bỏ thất thoát tại quầy giờ cao điểm, đồng thời cấu trúc dữ liệu hợp nhất ngay từ Giai đoạn 1 đảm bảo khi mở rộng sang đơn hàng mô hình 3D ở Giai đoạn 2–3 không phải làm lại sổ khách hàng hay Kanban.

**Independent Test**: Có thể kiểm thử độc lập bằng cách: (a) tạo khách hàng CRM và đơn hàng 55 ảnh dịch vụ `In ảnh 10x15` + `Ép plastic` để kiểm chứng công thức đơn giá bậc thang (`2.500 VNĐ/ảnh` thay vì `3.000 VNĐ/ảnh` + `2.000 VNĐ/ảnh` phụ phí); (b) kiểm tra bộ lọc `Chưa thu tiền` trên Kanban; (c) nhân bản đơn cũ sang đơn mới với toàn bộ quy cách giữ nguyên; (d) chạy tác vụ sao lưu dữ liệu và dọn tệp tạm đơn đã giao để xác nhận sổ CRM/đơn giá/preset còn nguyên vẹn trong khi dung lượng cache giảm rõ rệt.

**Acceptance Scenarios**:

1. **Given** bảng Kanban đang hiển thị các đơn hàng qua 4 cột `Mới`, `Đang làm`, `Đã in`, `Đã giao`, **When** nhân viên kéo thả chuyển trạng thái đơn hoặc bật bộ lọc **Chưa thu tiền**, **Then** trạng thái đơn cập nhật tức thì và bộ lọc chỉ hiển thị các đơn còn số dư công nợ kèm tổng tiền chưa thu.
2. **Given** khách quen có lịch sử giao dịch trên hệ thống CRM (tên, SĐT, Zalo, ghi chú sở thích, ngày bắt đầu, tổng số đơn, tổng doanh thu, công nợ hiện tại, ngày đơn gần nhất), **When** nhân viên gõ tìm tên/SĐT/Zalo và bấm **Nhân bản đơn cũ**, **Then** một đơn mới được tạo ngay với toàn bộ khổ giấy, kích thước ảnh, đường cắt, preset, bảng giá và thông tin khách hàng được sao chép sẵn, chỉ chờ thả ảnh mới.
3. **Given** bảng giá cấu hình sẵn các dịch vụ mẫu (ví dụ: `In ảnh 10x15` giá 3.000 VNĐ/ảnh, từ 50 ảnh còn 2.500 VNĐ/ảnh; `Ảnh thẻ 3x4` giá 30.000 VNĐ/bộ 6 ảnh trên giấy 10x15 cm; `Polaroid 6x9` giá 5.000 VNĐ/ảnh; `Ép plastic` giá 2.000 VNĐ/ảnh gia công cộng thêm), **When** nhân viên chọn dịch vụ hoặc thay đổi số lượng ảnh trong đơn, **Then** tổng tiền đơn, phụ phí gia công và thông số dàn trang tự động cập nhật chính xác và in được phiếu giao nhận.
4. **Given** xưởng lưu nhiều Preset cấu hình thường dùng và vận hành liên tục nhiều ngày trên ổ cứng máy cá nhân, **When** nhân viên chọn một Preset thì toàn bộ thông số dàn trang nạp lại trong 1 chạm; **When** chạy sao lưu hoặc dọn rác đơn hàng đã giao quá 14/30 ngày, **Then** bản sao lưu cơ sở dữ liệu được tạo an toàn (giữ tối thiểu 14 bản gần nhất), tệp tạm/ảnh cache được giải phóng nhưng toàn bộ hồ sơ khách hàng, doanh thu, công nợ và lịch sử thông số đơn vẫn còn nguyên vẹn.
5. **Given** người dùng mở thẻ **Xưởng 3D** hoặc **Trung tâm Mô hình (Model Hub)** trong Giai đoạn 1, **When** xem các tính năng của Giai đoạn 2–3 (tạo 3D, tách part/khớp/chốt) hoặc tải trước mô hình nâng cấp ảnh (như `SeedVR2`), **Then** hệ thống hiển thị rõ ràng trạng thái mô hình đã tải/chưa tải, xác minh tính toàn vẹn tệp tải về, giữ ranh giới trung thực các mục thuộc Giai đoạn 2–3 sắp ra mắt mà không gây gián đoạn luồng in ảnh 2D.

---

### Edge Cases

- **Tệp ảnh đầu vào hỏng, định dạng lạ hoặc thiếu quyền truy cập:** Hệ thống phải bỏ qua tệp lỗi kèm danh sách thông báo rõ tên tệp cho nhân viên thay vì làm sập cả lô 1.000 ảnh; với tham chiếu tệp cũ từ USB/thư mục đã rút ra hoặc đổi tên, hệ thống báo rõ "Không tìm thấy tệp gốc" và cho phép chọn lại thư mục liên kết.
- **Kích thước ảnh thành phẩm lớn hơn khổ giấy trừ lề:** Hệ thống phải cảnh báo trước khi dàn, không tự ý cắt xén thầm lặng hay tạo vòng lặp vô hạn khi xếp ô chữ nhật (`Multi-size` / `Grid`).
- **Tệp PDF bị khóa mật khẩu hoặc có trang quá khổ/xoay ngang:** Báo lỗi thân thiện với PDF có mật khẩu và chuẩn hóa hướng xoay trang PDF theo metadata kích thước thực của từng trang.
- **Cảnh báo ảnh mờ nhưng khách vẫn yêu cầu in:** Không chặn cứng thao tác xuất/in; giữ nguyên cờ cảnh báo để nhân viên xác nhận in sau khi đã tư vấn khách.
- **Tác vụ AI làm nét hoặc tải model trên máy 24 GB RAM khi mở song song nhiều ảnh:** Bộ điều phối bộ nhớ chỉ cho phép 1 tác vụ AI nặng chạy tại một thời điểm, hỗ trợ hủy ngang tức thì và giải phóng bộ nhớ sau khi xong để tránh làm treo thao tác quầy in 2D.
- **Sai số âm hoặc quá lớn khi cấu hình Căn lề máy in:** Chỉ cho phép giá trị bù hợp lý (ví dụ trong ngưỡng an toàn của khổ giấy) để tránh đẩy toàn bộ khung in ra khỏi vùng giấy vật lý.

---

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Hệ thống MUST vận hành theo kiến trúc ưu tiên xử lý cục bộ hoàn toàn (Local-first), không yêu cầu kết nối Internet hay gửi ảnh/PDF khách hàng ra máy chủ bên ngoài cho bất kỳ tác vụ dàn trang, chỉnh màu, làm nét AI đã tải sẵn hay in ấn nào.
- **FR-002**: Giao diện làm việc chính MUST cung cấp bàn làm việc đồ họa tương tác hiển thị trang in tỷ lệ thực 1:1 (thể hiện rõ lề, vùng an toàn, khe cắt, bo góc, vạch cắt), kèm luồng làm quen ban đầu (Onboarding Workflow) và quy trình tạo đơn 4 bước tuần tự.
- **FR-003**: Hệ thống MUST cho phép kéo thả tiếp nhận ảnh đơn lẻ, thư mục chứa nhiều ảnh (hỗ trợ xử lý lô tối thiểu 1.000 ảnh) và tệp PDF nhiều trang; mặc định lưu tham chiếu an toàn tới tệp gốc thay vì nhân bản toàn bộ ảnh gốc, trừ khi người dùng bật chế độ lưu trữ trọn gói đơn hàng.
- **FR-004**: Bảng thông số kỹ thuật thời gian thực MUST hiển thị tức thì tổng số ảnh, tổng số tờ giấy cần dùng, phần trăm diện tích giấy trắng bị lãng phí, cờ cảnh báo độ phân giải, đồng thời cho phép người dùng kéo thả hoán đổi vị trí giữa các bức ảnh sau khi dàn tự động.
- **FR-005**: Bộ máy dàn trang MUST hỗ trợ đầy đủ 6 chế độ bố cục (`grid`, `repeat`, `single`, `multi_size`, `collage`, `batch`), trong đó chế độ `multi_size` tự động tối ưu sắp đặt nhiều kích thước trên cùng một tờ giấy (hỗ trợ gắn dịch vụ/giá riêng theo từng cỡ ảnh) và chế độ `batch` tạo lượt in gom đơn nội bộ (không tính trùng tiền khách) với nhãn phân biệt đơn gốc và hỗ trợ đánh dấu các đơn gốc đã in.
- **FR-006**: Hệ thống MUST hỗ trợ đầy đủ các khổ giấy chuẩn (`A4`, `A5`, `10x15` cm), kích thước khung ảnh tùy biến và khổ giấy tùy biến theo đơn vị milimet kèm lưu danh mục/preset riêng của xưởng; hỗ trợ cấu hình viền vẽ lọt lòng (`thick_base` Polaroid, `thin`, `none`), bán kính bo góc (`cornerRadiusMm`), khe cắt (`gapBetweenPhotosMm`), lề 4 cạnh (`marginMm`), tràn lề giới hạn an toàn không chồng lấn (`bleedMarginMm`), và bộ đường cắt tối ưu cho cắt tay (`hasCutLines`, 4 kiểu: vạch ngoài lề, đường thẳng xuyên suốt mép tự ngắt khỏi ruột ảnh, đường cắt chung gộp một nét khi khe bằng 0, và vạch góc; nét hai tông tương phản cao; tùy chọn tối ưu hành lang cắt thẳng và nhãn thông số gọn ở lề giấy).
- **FR-007**: Phân hệ mẫu chuyên biệt MUST hỗ trợ: (a) Ảnh thẻ 3x4 (`30.0 × 40.0 mm`) mẫu tối đa dùng chung vạch cắt mép đạt chuẩn 49 tấm/tờ A4 (kèm mẫu lề an toàn 36 tấm/A4) và tự xoay ngang 10 tấm/tờ 10x15 cm; (b) Polaroid Mini (`54.0 × 86.0 mm`) đạt chuẩn 10 tấm/tờ A4 kèm nút 1 chạm đổi kiểu viền chân dày/viền mỏng; (c) Dải Photobooth 4 khung dọc; (d) tạo đơn từ Template và bộ 50 khung Giáng sinh/lễ hội (bao gồm đủ 8 mẫu chủ đạo trong đặc tả) giữ nguyên tỷ lệ khung khi thay đổi kích thước ảnh; (e) gợi ý tự động tận dụng 1–2 ô trống cuối tờ để chèn ảnh lồng khung tặng khách.
- **FR-008**: Hệ thống MUST hỗ trợ chỉnh sửa ảnh trực tiếp không phá hủy file gốc: cắt cúp và kéo tâm (`Crop & Pan` bằng bấm đúp chuột), nút `Tự chỉnh`, điều chỉnh độ sáng/tương phản/độ ấm-lạnh, 2 bộ lọc chân dung `Da sáng` và `Trong trẻo`, cùng nút **Áp dụng hàng loạt** cho toàn bộ ảnh trong cùng đơn.
- **FR-009**: Hệ thống MUST tự động tính mật độ điểm ảnh thực tế (`calculatedDpi`) theo kích thước pixel ảnh và kích thước ô in; nếu `< 200 DPI` thì gắn nhãn cảnh báo **Ảnh bị nhắc mờ** kèm 3 phương án gợi ý xử lý.
- **FR-010**: Hệ thống MUST bóc tách trực tiếp từng trang tệp PDF thiệp mời thành đối tượng đồ họa độc lập sắc nét để đưa vào bố cục dàn trang ở độ phân giải in 300 DPI.
- **FR-011**: Hệ thống MUST cung cấp module Làm nét AI cục bộ với 2 mức: mức nhanh hàng loạt (phù hợp ảnh thẻ, đơn nhiều ảnh) và mức phục hồi chi tiết cao **SeedVR2** (tùy chọn tải về từ Trung tâm Mô hình với cơ chế điều phối chỉ chạy 1 tác vụ AI nặng tại một thời điểm), kèm thanh trượt so sánh Trước/Sau và giữ cân bằng tông màu gốc.
- **FR-012**: Hệ thống MUST hỗ trợ hai phương thức xuất bản in: (1) xuất tệp PDF chất lượng in 300 DPI (tùy chọn không gian màu `sRGB` hoặc `CMYK` theo hồ sơ máy in) tích hợp vạch cắt tiêu chuẩn và (2) gửi lệnh in trực tiếp tới máy in vật lý của hệ điều hành với tùy chọn mặc định khóa tỷ lệ 1:1 (chống tự co cỡ) và hộp thoại nhắc in thử 1 tờ mẫu trước khi in hàng loạt.
- **FR-013**: Hệ thống MUST cung cấp công cụ Căn lề máy in (in trang kiểm tra Test Sheet có khung cách mép 15 mm, nhập sai lệch đo thực tế 4 cạnh Trên/Dưới/Trái/Phải bằng mm để bù trừ tịnh tiến cân tâm tự động mà không làm biến dạng tỷ lệ 1:1 khi in thẳng, kèm tùy chọn áp dụng khi xuất PDF riêng máy in) và Quản lý màu (gán tệp hồ sơ màu ICC Profile cho từng cấu hình máy in kèm bật/tắt chế độ Mô phỏng màu in Soft Proofing).
- **FR-014**: Hệ thống MUST cung cấp bảng Kanban 4 cột (`Mới`, `Đang làm`, `Đã in`, `Đã giao`) kèm bộ lọc **Chưa thu tiền**, quản lý hồ sơ khách quen CRM (tên, SĐT, Zalo, ghi chú, ngày bắt đầu, tổng số đơn, tổng doanh thu, công nợ, ngày đơn cuối) có tìm kiếm tức thì và tính năng **Nhân bản đơn cũ** một chạm.
- **FR-015**: Hệ thống MUST quản lý Bảng giá dịch vụ linh hoạt (hỗ trợ giá tiêu chuẩn, giá bậc thang theo ngưỡng số lượng, định lượng mỗi bộ và dịch vụ gia công cộng thêm như `Ép plastic`), tự động tính tổng tiền, công nợ, in phiếu giao nhận và lưu/nạp **Bộ thiết lập (Preset)** cá nhân hóa cho từng ca làm việc.
- **FR-016**: Hệ thống MUST tách biệt dữ liệu có cấu trúc (đơn hàng, khách hàng CRM, bảng giá, preset, cấu hình máy in) khỏi các tệp nhị phân nặng, hỗ trợ sao lưu định kỳ dữ liệu CRM (giữ tối thiểu 14 bản sao lưu), dọn tệp tạm/ảnh đầu ra của đơn đã giao (14/30 ngày) mà không mất lịch sử kinh doanh, và hỗ trợ chọn vị trí thư mục lưu dự án/mô hình AI (kể cả ổ cứng ngoài).
- **FR-017**: Khung ứng dụng hợp nhất MUST sử dụng chung sổ khách hàng CRM, bảng Kanban, bảng giá và Trung tâm Quản lý Mô hình AI cho cả luồng 2D hiện tại và phân hệ 3D tương lai (hiển thị trạng thái xác minh chữ ký toàn vẹn tệp khi tải mô hình, đồng thời đánh dấu rõ các chức năng sáng tạo ảnh AI, tạo 3D & tách part/khớp/chốt thuộc các giai đoạn tiếp theo).
- **FR-018**: Giao diện người dùng MUST tuân thủ thiết kế bản địa thân thiện trên máy tính cá nhân với đầy đủ **Chế độ Sáng (Light Mode), Chế độ Tối (Dark Mode) và Theo hệ thống**, luôn bảo toàn nền tờ giấy in trên khung xem trước 1:1 ở sắc trắng chuẩn mực để không sai lệch cảm nhận màu ảnh; đồng thời hỗ trợ chuyển đổi tức thì **Tiếng Việt (mặc định ưu tiên) và Tiếng Anh**.
- **FR-019**: Hệ thống MUST tối ưu hiệu năng và điện năng cho máy tính xách tay: tự động theo dõi mức áp lực bộ nhớ, trạng thái nhiệt độ và chế độ tiết kiệm pin để điều tiết tác vụ xử lý nền, đảm bảo thao tác quầy in luôn mượt mà và không làm quá nhiệt hoặc cạn pin bất thường.

### Key Entities

- **Customer (Khách hàng CRM)**: Định danh, họ tên, số điện thoại, tài khoản Zalo, ghi chú sở thích, ngày bắt đầu, tổng số đơn, tổng doanh thu tích lũy, công nợ hiện tại, ngày đơn gần nhất.
- **PrintOrder (Đơn hàng hợp nhất)**: Định danh, tên/mã đơn, loại đơn (ảnh 2D, mô hình 3D hoặc hỗn hợp), liên kết khách hàng, trạng thái Kanban (`new`, `in_progress`, `printed`, `delivered`), trạng thái thanh toán (`paid`, `unpaid`), tổng tiền, số tiền còn nợ, khổ giấy chuẩn/tùy biến, chế độ bố cục, kiểu đường cắt và tùy chọn tối ưu cắt tay/nhãn lề, liên kết dịch vụ/preset/mẫu/máy in, chế độ lưu trữ tệp, danh sách mục ảnh & phụ phí gia công.
- **OrderPhotoItem (Mục ảnh trong đơn)**: Tham chiếu tệp gốc hoặc trang PDF, kích thước in (mm), số lượng, tọa độ cắt cúp (`crop_x`, `crop_y`, `zoom`), thông số chỉnh màu (`brightness`, `contrast`, `temperature`, `preset_name`), kiểu viền (`thick_base`, `thin`, `none`), bán kính bo góc (mm), cờ tràn lề, mẫu khung theo mùa, cờ Polaroid mini, chỉ số DPI tính toán, cờ cảnh báo ảnh mờ và thông tin đã làm nét AI (bao gồm mô hình đã áp dụng).
- **ServiceItem (Dịch vụ & Bảng giá)**: Tên dịch vụ, đơn giá tiêu chuẩn, ngưỡng áp dụng giá bậc thang, đơn giá bậc thang, kích thước ảnh mặc định, khổ giấy mặc định, số ảnh mỗi bộ, cờ dịch vụ gia công cộng thêm (`isAddon`).
- **PrintPreset (Bộ thiết lập sẵn)**: Tên preset, khổ giấy chuẩn hoặc tùy biến, kích thước ảnh, khoảng cách khe (mm), lề 4 cạnh (mm), độ tràn lề (mm), kiểu viền, bo góc (mm), cờ vạch cắt, kiểu đường cắt, độ dày nét cắt và tùy chọn tối ưu cắt tay/nhãn lề.
- **PrinterConfiguration (Cấu hình máy in & màu sắc)**: Tên hiển thị, tên hàng đợi máy in hệ thống, đường dẫn hồ sơ màu ICC, độ lệch bù trừ 4 cạnh (mm), độ phân giải mặc định (300/600/1200 DPI), danh sách khổ giấy hỗ trợ.
- **PrintTemplate (Mẫu in & Khung theo mùa)**: Tên mẫu, nhóm (`seasonal`, `photobooth`, `polaroid`, `identity_card`, `general`), mùa vụ (`christmas`, `tet`, `teachers_day`, `summer`), hình thu nhỏ xem trước, khổ giấy, chế độ bố cục, viền và bo góc mặc định, lớp phủ khung viền.
- **InstalledAIModel (Mô hình AI mở cục bộ)**: Mã mô hình, phân loại (làm nét 2D / tách nền / tạo 3D), mức tiêu thụ bộ nhớ ước tính, kích thước tải về, mã kiểm tra toàn vẹn, trạng thái sẵn sàng và đường dẫn lưu trữ cục bộ.
- **AppPreferences (Tùy chọn ứng dụng)**: Chế độ giao diện (Sáng/Tối/Hệ thống), ngôn ngữ hiển thị (Tiếng Việt mặc định / Tiếng Anh), đơn vị hiển thị kích thước (mm/cm), chế độ tôn trọng tiết kiệm pin máy tính xách tay, thư mục lưu dự án/mô hình tùy chọn và cấu hình cổng riêng tư cho kết nối AI đám mây tương lai.

---

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001 (Năng lực xử lý lô lớn)**: Kéo thả và dàn tự động **1.000 ảnh 6x9 cm** sang **112 tờ A4** có vạch cắt và xuất hoàn chỉnh ra tệp PDF trong **<= 2 phút** trên máy tính đích mà không làm treo giao diện thao tác.
- **SC-002 (Tiết kiệm giấy in)**: Chế độ `Multi-size` khi dàn đơn nhiều kích thước (ví dụ kết hợp 6x9 cm, 10x15 cm, 13x18 cm và 3x4 cm) đạt hiệu suất sử dụng diện tích tờ giấy từ **76% đến 91%** (lãng phí <= 24%).
- **SC-003 (Độ chính xác kích thước vật lý 1:1)**: Kích thước khung ảnh và vạch cắt trên tệp PDF xuất ra khớp chính xác kích thước milimet đã cấu hình (ảnh thẻ 3x4 đúng 30.0 x 40.0 mm, sai số hình học **<= 0.1 mm**) và giữ nguyên 100% khi in trực tiếp.
- **SC-004 (Tốc độ thao tác tại quầy)**: Nhân viên có thể tạo đơn từ khách quen bằng **Nhân bản đơn cũ**, thay ảnh và xuất file in mới trong **<= 30 giây**; tra cứu CRM theo tên/SĐT/Zalo trả kết quả gần như tức thì (**< 100 ms** với tập dữ liệu hàng nghìn khách hàng).
- **SC-005 (Độ chính xác tính giá & quản trị công nợ)**: 100% đơn hàng áp dụng bảng giá bậc thang và dịch vụ gia công cộng thêm tính ra đúng tổng tiền và số dư công nợ theo quy tắc đã cấu hình; bộ lọc `Chưa thu tiền` đối soát khớp 100% tổng công nợ tồn đọng.
- **SC-006 (An toàn dữ liệu & tối ưu bộ nhớ máy cục bộ)**: 0% thao tác chỉnh sửa ảnh làm biến đổi tệp gốc của khách hàng; dàn và xuất PDF lô 1.000 ảnh không gây đầy bộ nhớ máy (giữ mức tiêu thụ bộ nhớ đỉnh dưới ngưỡng gây chậm máy); dữ liệu CRM và cấu hình có thể sao lưu và khôi phục trọn vẹn.
- **SC-007 (Mức độ sẵn sàng cho người dùng mới)**: Nhân viên mới chưa từng sử dụng phần mềm hoàn thành quy trình 4 bước từ khởi tạo đơn đến xuất tệp PDF in thử đầu tiên trong **<= 5 phút** nhờ chế độ hướng dẫn làm quen tích hợp.
- **SC-008 (Tiện ích cắt tay thực tế & Trải nghiệm đa chế độ/song ngữ)**: Với khổ ảnh & khổ giấy tùy biến, 100% đường cắt tối ưu không đè lên nội dung ruột ảnh, vạch ngoài lề còn nguyên vẹn sau nhát cắt đầu tiên, và đường cắt chung gộp 1 nét duy nhất khi khe bằng 0; người dùng chuyển đổi giữa Light Mode ↔ Dark Mode (nền giấy 1:1 giữ nguyên trắng chuẩn) và Tiếng Việt ↔ Tiếng Anh tức thì với toàn bộ chuỗi giao diện chính xác không vỡ bố cục.

---

## Assumptions

- Môi trường vận hành mục tiêu của Giai đoạn 1 là máy tính xách tay hoặc máy trạm macOS Apple Silicon (ưu tiên cấu hình 24 GB bộ nhớ hợp nhất như MacBook Pro M4 Pro) sử dụng máy in phun hoặc máy in nhiệt đã cài trình điều khiển chuẩn của hệ điều hành.
- Các mô hình làm nét AI nặng như **SeedVR2** không đóng gói sẵn trong bộ cài ban đầu để giữ ứng dụng gọn nhẹ; người dùng có thể dùng ngay bộ làm nét nhanh hoặc chủ động tải **SeedVR2** một lần khi có mạng qua Trung tâm Mô hình trong ứng dụng.
- Bộ 50 khung Giáng sinh và lễ hội được sinh/đóng gói sẵn bằng tài nguyên đồ họa vector/ảnh độ phân giải cao đi kèm ứng dụng (trong đó 8 mẫu chủ đạo được thiết kế nổi bật theo đúng mô tả thương mại).
- Đơn vị tiền tệ mặc định hiển thị tại quầy là **VNĐ** và đơn vị đo hình học mặc định là **milimet (mm)** để khớp với thước đo vật lý và khổ giấy in ảnh tại Việt Nam.
