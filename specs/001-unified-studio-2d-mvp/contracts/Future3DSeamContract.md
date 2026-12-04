# Contract: `PrintCraft3DBridge` — Seam Cho Giai Đoạn 2 (Gemini Creative + Full `form3d` 3D Studio) & Giai Đoạn 3 (C++ `Manifold`)

**Module**: `PrintCraft3DBridge`  
**Status in Phase 1 (`001-unified-studio-2d-mvp`)**: Định nghĩa đầy đủ hợp đồng chuẩn cho phân hệ Gemini Creative Studio (`agy` Google One AI Pro / Keychain API Key), toàn bộ luồng quy trình kế thừa 100% từ `form3d` (Studio 5 bước, Lite 4 bước, 3D Viewport), danh mục model 3D open-source macOS trong Model Hub, và kiểm tra tính sẵn sàng môi trường (`uv` / Xcode C++ / `agy` đã cấu hình); **chưa thực thi gọi AI Creative, dựng 3D và tách part/khớp/chốt** (triển khai ở Giai đoạn 2 và Giai đoạn 3 sau cùng).

---

## 1A. Phase 2 Seam: Gemini Creative Studio (Google One AI Pro / `agy` + Official API Key)

```swift
public enum GeminiConnectorMode: String, Sendable, Codable, CaseIterable {
    case disabled
    case agyGoogleOnePro   // Gọi agy CLI do người dùng chọn qua NSOpenPanel (dùng quota Google One AI Pro)
    case geminiApiKey      // Gọi trực tiếp REST Google Gemini Image API (Key lưu macOS Keychain)
}

public enum PrintStylePreset: String, Sendable, Codable, CaseIterable {
    case chibiVinylToy          // Tối ưu khối tròn 3D cho in FDM/Resin
    case clayFigurine           // Đất sét ánh sáng studio phẳng ít bóng đổ (chuẩn dựng mesh)
    case sculptureBust          // Tượng bán thân cổ điển
    case turnaround2x2Ortho     // Chuyển 1 ảnh đơn -> sheet 4 góc Front/Left/Back/Right 2x2 nền trắng
    case idPhotoBackdropClean   // Dọn sạch/đổi phông ảnh thẻ 2D chuẩn màu
    case outpaintBleedExtend    // Bù nền ngoài rìa cho tràn lề/khung 2D
    case animeWatercolor2D      // Chuyển phong cách tranh 2D để in thiệp/ảnh
    case studioPortraitLighting // Tối ưu ánh sáng chân dung in ảnh
}

public struct CloudPrivacyConsentToken: Sendable, Codable, Equatable {
    public let grantedAt: Date
    public let scopeDescription: String
}

public struct CreativeImageRequest: Sendable, Codable {
    public let sourceImageURL: URL?
    public let prompt: String
    public let stylePreset: PrintStylePreset
    public let targetAspectRatio: String         // "1:1" (2x2 turnaround), "3:4", "2:3"...
    public let targetDestination: OrderKind        // .photo2D | .model3D
    public let consentToken: CloudPrivacyConsentToken
}

public protocol GeminiCreativeStudioProtocol: Sendable {
    func currentConnectorStatus() async -> GeminiConnectorStatus
    func generateOrTransformImage(_ request: CreativeImageRequest, outputURL: URL) async throws -> CreativeImageResult
}
```

### Ràng buộc Bảo mật, Pháp lý & Tối ưu MacBook (Gemini Creative)
1. **Con đường kết nối hợp chuẩn (Zero scraping/bypass)**: Chỉ dùng (a) `agy` CLI được người dùng chọn trực tiếp từ `NSOpenPanel` lưu vào `AppPreferences.confirmedAgyBinaryPath` và thực thi bằng Swift `Process` không qua shell, hoặc (b) Gemini API Key lưu trong **macOS Keychain** (`com.printcraft.studio.gemini`). Tuyệt đối không mở API HTTP đặt đường dẫn `agy`, không tự cào cookie trình duyệt.
2. **Cổng Quyền Riêng Tư Opt-In**: Mặc định `.disabled`; yêu cầu `CloudPrivacyConsentToken` xác nhận trước khi tải ảnh khách hàng ra khỏi Mac.
3. **Siêu nhẹ cho MacBook Pro M4 Pro**: Không nạp thêm model tỷ tham số vào 24 GB Unified Memory (`< 50 MB` RAM cục bộ); kết quả 2D có thể đẩy qua `SeedVR2` cục bộ để đạt 300 DPI, hoặc kết quả 2×2 đưa thẳng sang quy trình 3D của `M2.2`.

---

## 1B. Phase 2 Seam: Kế Thừa 100% `form3d` (Studio 5 Bước, Lite 4 Bước, 3D Viewport & `uv` Worker)

```swift
public enum Model3DEngineKind: String, Sendable, Codable, CaseIterable {
    case hunyuan3d2MiniTurbo = "hunyuan3d-2mini-turbo"   // Recommended default (~2.5-3.5 GB, 6-10 GB RAM)
    case hunyuan3d2MvTurbo   = "hunyuan3d-2mv-turbo"     // 4-view orthographic (~6.3 GB, 12-16 GB RAM)
    case tripoSR             = "triposr"                 // Fast draft (~1.6 GB, 4-6 GB RAM)
    case tripoSG             = "triposg"                 // Sharp single-image geometry (~4-6 GB)
    case pixal3dMlx          = "pixal3d-mlx"             // Pure Apple MLX (~4-6 GB)
    case trellis512          = "trellis-512-mlx"         // High-detail 512^3 (~10-15 GB, 16-22 GB RAM)
    case remoteColab         = "remote-colab-tunnel"     // Optional CUDA offload
}

public enum Studio3DStep: Int, Sendable, Codable, CaseIterable {
    case step1PromptOptimize = 1
    case step2Turnaround2x2 = 2
    case step3SliceAndRemoveBg = 3
    case step4MultimodalViewQA = 4
    case step5ReconstructAndPostprocess = 5
}

public enum ViewportShadingMode: String, Sendable, Codable, CaseIterable {
    case studio
    case clay
    case wireframe
}

public enum OrthoCameraView: String, Sendable, Codable, CaseIterable {
    case front
    case left
    case back
    case right
}

public struct TurnaroundSheetCalibration: Sendable, Codable, Equatable {
    public var crossCenterXNormalized: Double   // 0.0...1.0 (default auto gutter-valley)
    public var crossCenterYNormalized: Double   // 0.0...1.0
    public var trimMarginPercent: Double
    public var normalizeHeightAndBaseline: Bool
    public var slotOrder: [OrthoCameraView]       // Supports drag-swap & Quick Swap L/R
}

public protocol Generation3DWorkerProtocol: Sendable {
    func checkEnvironment() async -> Worker3DEnvironmentStatus
    func runGeneration(request: Generation3DRequest) -> AsyncThrowingStream<Generation3DProgressEvent, Error>
    func terminateIdleWorker() async
}
```

### Quy chuẩn kế thừa `form3d` & bảo mật (Khắc phục toàn bộ lỗ hổng từ `form3d`)
1. **Đầy đủ 100% luồng quy trình `form3d`**:
   - *Studio Mode (5 bước)*: Bước 1 (`step1_image_prompt.schema.json`) → Bước 2 sheet 2×2 `1024×1024` → Bước 3 cắt 4 ô `512×512` + tách nền `rembg`/BiRefNet + dọn alpha component → Bước 4 QA 4 góc multimodal (`step4_3d_config.schema.json`: kiểm tra đúng mặt `Front/Left/Back/Right`, octree resolution, steps, guidance, target mm, Taubin smooth) → Bước 5 dựng 3D & hậu kỳ chuẩn in (`Y-up -> Z-up`, đặt đáy `Z = 0`, scale mm, sửa normal hướng ngoài, `.stl`/`.glb`/clay 2×2/`manifest.json`).
   - *Lite Mode (4 bước BYO-Image)*: Prompt Builder song ngữ VN/EN + bảng DO/DON'T + Cute Robot Demo/Replay Mode + tự phân tích CV tìm rãnh cắt (`gutter valley`) + Interactive Crosshair kéo chuột + chuẩn hóa chiều cao/đường chân + hoán đổi kéo-thả 4 góc & nút **Quick Swap L/R**.
   - *Background Jobs & Viewport 3D*: Chạy job nền độc lập có thể chuyển tab sang 2D, tiếp tục từ chặng bất kỳ (`fromStep...toStep`), quản lý thư mục dự án `proj_XXXX`, và trình xem 3D 120Hz `Metal`/`SceneKit` hỗ trợ `Orbit`, đồng bộ góc camera 2D↔3D (`OrthoCameraView`) và tô bóng `Studio`/`Clay`/`Wireframe`.
2. **Không mở HTTP Server công khai với `CORS *`**: Worker chạy theo yêu cầu qua subprocess do `PrintCraftApp` sở hữu, giao tiếp nội bộ qua **Unix Domain Socket** (`~/Library/Caches/PrintCraftStudio/worker3d.sock`, quyền `0600`) hoặc stdio JSON-RPC; tuyệt đối không nhận đường dẫn binary từ bên ngoài.
3. **Project ID Whitelist**: Mọi ID dự án 3D bắt buộc khớp `^proj_[0-9]{4}$` và chuẩn hóa đường dẫn trong `projects/models_3d/`.
4. **Memory Arbiter Integration**: Trước khi khởi chạy `runGeneration`, bắt buộc xin cấp slot qua `MemoryArbiter.acquireSlot` (tự động unload `SeedVR2` nếu đang nạp). Khi kết thúc hoặc rỗi 60s, worker tự tắt tiến trình Python để hoàn trả 100% Unified Memory.
5. **Quyết định đề xuất cho Giai đoạn 2 *(tái xác nhận khi mở đặc tả Phase 2)***:
   - *Lite Mode 1 ảnh vs 2x2*: 1 ảnh đơn đi thẳng vào model single-view (`Hunyuan3D-2mini-Turbo`, `TripoSR`, `TripoSG`, `Pixal3D-MLX`, `TRELLIS`); sheet 2x2 đi vào `Hunyuan3D-2mv-Turbo`.
   - *Định dạng in mặc định*: Hình học đơn sắc watertight `.stl` / `.3mf` không texture (tiết kiệm 4–6 GB RAM); `.glb` có màu dùng để xem trước trong viewport; giữ vật liệu đa màu sau cắt để ở Phase 3.5.
   - *`remote-colab-tunnel`*: Tắt mặc định, yêu cầu màn hình xác nhận quyền riêng tư mỗi phiên; dùng script worker đi kèm kết nối qua HTTPS TLS Cloudflare Tunnel (hoặc SSH tunnel) kèm **Bearer token ngẫu nhiên 256-bit theo phiên**, không mở `CORS *`.

---

## 2. Phase 3 Seam (Last): C++20 `Manifold` Geometry & Print Prep

```swift
public enum ConnectorKind: String, Sendable, Codable {
    case cylindricalPeg      // Chốt trụ + vát mép (chamfered dowel)
    case squareKey           // Chốt vuông chống xoay
    case dovetail            // Ngàm đuôi én
}

public enum JointKind: String, Sendable, Codable {
    case ballAndSocket       // Khớp cầu (figure/búp bê)
    case snapHinge           // Khớp bản lề
}

public enum CutRegion: Sendable, Codable, Equatable {
    case infinitePlane
    case scopedBoundingBox(centerMm: SIMD3<Double>, extentsMm: SIMD3<Double>)
}

public struct PartSplitRequest: Sendable, Codable {
    public let sourceMeshURL: URL
    public let planeNormal: SIMD3<Double>
    public let planeOriginMm: SIMD3<Double>
    public let cutRegion: CutRegion
    public let connectorKind: ConnectorKind?
    public let clearanceToleranceMm: Double     // Radial clearance per side: default 0.20 mm FDM, 0.10 mm Resin
    public let exportPinsSeparatelyFlat: Bool   // Default: true (both faces get female sockets, pins export flat at Z=0)
}

public protocol MeshPrintPrepProtocol: Sendable {
    func splitMeshAndAddConnectors(_ request: PartSplitRequest, outputDir: URL) async throws -> PartSplitResult
    func generateArticulatedJoint(_ request: JointPrepRequest, outputDir: URL) async throws -> PartSplitResult
}
```

- Triển khai thực tế ở **Giai đoạn 3 (sau cùng)** bằng **Swift 6 C++ Interop** liên kết tĩnh trực tiếp tới thư viện **C++20 `Manifold`** (bảo đảm 100% đầu ra watertight để in FDM/Resin, không lỗi boolean hở mặt).
- **Quyết định đề xuất cho Giai đoạn 3 *(tái xác nhận khi mở đặc tả Phase 3)***: `scopedBoundingBox` chỉ tách đảo/vùng chọn cục bộ không cắt ngang thân; `generateArticulatedJoint` tự thực hiện cắt cục bộ + tạo hốc khớp nguyên tử; mesh AI lỗi non-manifold qua bước dọn thành phần + remesh voxel/SDF cục bộ trước `Manifold` (Resin hollowing/drain holes để Phase 3.5); thành mỏng `< 1.2 mm` FDM / `< 1.0 mm` Resin tự thu nhỏ chốt tới tối thiểu đường kính `3.0 mm`, nếu vẫn xuyên vỏ thì chặn đặt chốt tại vị trí đó và cảnh báo đỏ để người dùng dời chốt.
