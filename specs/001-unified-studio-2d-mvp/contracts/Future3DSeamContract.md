# Contract: `PrintCraft3DBridge` — Seam Cho Giai Đoạn 2 (3D AI) & Giai Đoạn 3 (C++ `Manifold`)

**Module**: `PrintCraft3DBridge`  
**Status in Phase 1 (`001-unified-studio-2d-mvp`)**: Chỉ định nghĩa interface hợp đồng, danh mục model 3D open-source macOS trong Model Hub, và kiểm tra tính sẵn sàng môi trường (`uv` / Xcode C++); **chưa thực thi dựng 3D và tách part/khớp/chốt** (triển khai ở Giai đoạn 2 và Giai đoạn 3 sau cùng).

---

## 1. Phase 2 Seam: On-Demand Python `uv` AI 3D Worker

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

public protocol Generation3DWorkerProtocol: Sendable {
    func checkEnvironment() async -> Worker3DEnvironmentStatus
    func runGeneration(request: Generation3DRequest) -> AsyncThrowingStream<Generation3DProgressEvent, Error>
    func terminateIdleWorker() async
}
```

### Quy chuẩn bảo mật bắt buộc (Khắc phục toàn bộ lỗ hổng từ `form3d`)
1. **Không mở HTTP Server công khai với `CORS *`**: Worker chạy theo yêu cầu qua subprocess do `PrintCraftApp` sở hữu, giao tiếp nội bộ qua **Unix Domain Socket** (`~/Library/Caches/PrintCraftStudio/worker3d.sock`, quyền `0600`) hoặc stdio JSON-RPC; tuyệt đối không nhận đường dẫn binary từ bên ngoài.
2. **Project ID Whitelist**: Mọi ID dự án 3D bắt buộc khớp `^proj_[0-9]{4}$` và chuẩn hóa đường dẫn trong `projects/models_3d/`.
3. **Memory Arbiter Integration**: Trước khi khởi chạy `runGeneration`, bắt buộc xin cấp slot qua `MemoryArbiter.acquireSlot` (tự động unload `SeedVR2` nếu đang nạp). Khi kết thúc hoặc rỗi 60s, worker tự tắt tiến trình Python để hoàn trả 100% Unified Memory.
4. **Quyết định đề xuất cho Giai đoạn 2 *(tái xác nhận khi mở đặc tả Phase 2)***:
   - *Lite Mode 1 ảnh vs 2x2*: 1 ảnh đơn đi thẳng vào model single-view (`Hunyuan3D-2mini-Turbo`, `TripoSR`, `TripoSG`, `Pixal3D-MLX`, `TRELLIS`); sheet 2x2 đi vào `Hunyuan3D-2mv-Turbo`.
   - *Prompt Studio*: Hỗ trợ Prompt Builder 0 GB (copy sang AI ngoài) và tùy chọn tải model T2I cục bộ (`FLUX.1-schnell-4bit-mlx`, ~6–7 GB, SHA-256) chạy tuần tự qua `MemoryArbiter` (xả T2I xong mới nạp model 3D).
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
