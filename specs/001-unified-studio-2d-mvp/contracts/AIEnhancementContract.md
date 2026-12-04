# Contract: `PrintCraftAI` — MemoryArbiter, AI Upscaling (Core ML & SeedVR2) & Model Hub

**Module**: `PrintCraftAI` (depends on `PrintCraftCore`; optional `MLX-Swift` + `CoreML`)

---

## 1. `MemoryArbiter` Actor (24 GB Unified Memory Protection)

```swift
public actor MemoryArbiter {
    public let systemPhysicalMemoryGb: Double
    public let maxSafeAiBudgetGb: Double        // Default: 17.5 GB on 24 GB MacBook Pro M4 Pro
    public private(set) var activeModelId: String?

    public func acquireSlot(for model: InstalledAIModel) async throws -> AIModelLease
    public func releaseSlot(_ lease: AIModelLease) async
    public func unloadAllIdleModels() async
}
```

- **Quy tắc bất biến**:
  1. Tại bất kỳ thời điểm nào, tối đa **01 mô hình AI nặng** (`estimatedPeakRamGb >= 2.0 GB`) được giữ trên Unified Memory/GPU.
  2. Nếu có `activeModelId` khác đang rỗi, `acquireSlot` MUST gọi handler `unload` của mô hình cũ và xóa cache Metal (`MLX.GPU.clearCache()`) trước khi nạp mô hình mới. Nếu mô hình khác đang chạy dở tác vụ chưa hủy, trả về lỗi chờ có kiểm soát (`AIError.modelBusy`) hoặc xếp hàng tuần tự — tuyệt đối không nạp song song 2 model nặng gây OOM.
  3. Từ chối nạp model có `estimatedPeakRamGb > maxSafeAiBudgetGb` nếu người dùng không xác nhận chế độ **VAE Tiling** bắt buộc (ví dụ `SeedVR2-7B` trên máy 24 GB).
  4. Tự động kích hoạt `unloadAllIdleModels()` sau 60 giây không có job mới hoặc khi nhận `NSApplication` memory pressure warning.

---

## 2. Two-Tier Image Upscaling Protocol

```swift
public struct UpscaleRequest: Sendable {
    public let itemId: String
    public let sourceURL: URL
    public let scaleFactor: Int                 // 2 or 4
    public let tier: UpscaleTier                // .fastBatch (Core ML) | .seedVR2Restore (MLX-Swift)
    public let modelId: String
    public let preserveOriginalColorLab: Bool   // Default: true for SeedVR2
    public let enableVaeTiling: Bool
    public let tileSizePx: Int                  // Default: 512 or 768
}

public protocol ImageUpscalerProtocol: Sendable {
    func upscale(
        _ request: UpscaleRequest,
        outputURL: URL,
        onProgress: @Sendable (Double, String) -> Void
    ) async throws -> UpscaleResult
}
```

- **Mức 1 — `fastBatch` (Core ML ANE)**:
  - Hỗ trợ `real-esrgan-x4-coreml` và `gfpgan-face-restore-coreml` (hoặc bộ lọc khử nhiễu/làm nét chi tiết Core ML tích hợp). Chạy dưới `1.5 GB` RAM, bảo toàn đặc điểm khuôn mặt cho ảnh thẻ.
- **Mức 2 — `seedVR2Restore` (MLX-Swift Native)**:
  - Mặc định đề xuất cho M4 Pro 24 GB: **`seedvr2-3b-mlx-int8`** (~2.8–3.5 GB tải về, ~6–9 GB RAM đỉnh).
  - Tùy chọn nâng cao trong Model Hub: **`seedvr2-3b-mlx-fp16`** (~7.9 GB) và **`seedvr2-7b-q4`** (~6.8–8.0 GB, **bắt buộc `enableVaeTiling = true`**).
  - Bắt buộc chạy bước **LAB Color Matching** giữa ảnh đầu ra từ SeedVR2 và ảnh gốc (khi `preserveOriginalColorLab == true`) để ngăn lệch tông da/màu áo khi in thương mại.
  - Hỗ trợ `Task.isCancelled` để nhân viên hủy ngang tức thì nếu cần giải phóng GPU ngay.

---

## 3. Model Hub Download & Verification Contract

```swift
public protocol AIModelHubProtocol: Sendable {
    func catalog() async -> [InstalledAIModel]
    func downloadModel(modelId: String, onProgress: @Sendable (ModelDownloadProgress) -> Void) async throws -> InstalledAIModel
    func deleteModel(modelId: String) async throws
    func verifyModelIntegrity(modelId: String) async throws -> Bool
}
```

- **Ràng buộc bảo mật**:
  - Mọi URL tải model phải thuộc danh sách nguồn đã ghim trong catalog (không cho phép nhập URL thực thi tùy ý qua API mạng ngoài app).
  - Trước khi tải: kiểm tra dung lượng SSD trống `>= 2 × estimatedDownloadMb`.
  - Sau khi tải: tính **SHA-256** streaming; nếu không khớp `expectedSha256` thì xóa file hỏng, đánh dấu `.corrupted` và ném lỗi `AIError.checksumMismatch`.
