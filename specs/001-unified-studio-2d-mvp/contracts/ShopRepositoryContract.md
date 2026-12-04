# Contract: `PrintCraftShop` — ShopRepository & Storage Lifecycle

**Module**: `PrintCraftShop` (depends on `PrintCraftCore`, `GRDB.swift`)  
**Canonical Data Model**: [data-model.md](../data-model.md)

---

## 1. Security & Path Boundaries

- Mọi `orderId` thao tác với filesystem (`projects/orders_2d/<orderId>`) MUST vượt qua kiểm tra `OrderIDValidator.validate(_ id: String) throws`: khớp regex `^ord_[a-zA-Z0-9_-]{8,40}$`, cấm `.` / `..` / `/` / `\\`, và đường dẫn đích `.standardizedFileURL` MUST nằm bên trong `StoragePaths.orders2DDirectory`.
- Mọi ảnh khách hàng 2D mặc định nạp bằng `SecurityScopedBookmarkService.createBookmark(for: url)` + tạo thumbnail nhẹ `~20 KB` HEIC vào `~/Library/Caches/PrintCraftStudio/thumbnails/`. Không copy nguyên ảnh gốc trừ khi `order.storageMode == .archivedCopy`.

---

## 2. Public Interfaces (`Swift 6 Sendable`)

```swift
public protocol ShopRepositoryProtocol: Sendable {
    // Customers & FTS5 CRM
    func upsertCustomer(_ customer: Customer) async throws -> Customer
    func searchCustomers(query: String, limit: Int) async throws -> [Customer]
    func fetchCustomerSummary(id: String) async throws -> CustomerDetailSummary?

    // Orders & Kanban
    func createOrder(_ draft: NewOrderDraft) async throws -> PrintOrderAggregate
    func fetchOrder(id: String) async throws -> PrintOrderAggregate?
    func fetchKanbanOrders(filter: KanbanFilter) async throws -> [OrderStatus: [PrintOrderSummary]]
    func updateOrderStatus(orderId: String, to status: OrderStatus) async throws -> PrintOrder
    func recordPayment(orderId: String, paidAmountVnd: Int64) async throws -> PrintOrder
    func cloneOrder(sourceOrderId: String, newOrderName: String?) async throws -> PrintOrderAggregate

    // Items, Swaps, Batch Edits & Pricing
    func addPhotoItems(orderId: String, items: [OrderPhotoItem]) async throws -> PrintOrderAggregate
    func reorderPhotoSlots(orderId: String, orderedItemIds: [String]) async throws -> [OrderPhotoItem]
    func applyColorAdjustmentsToAllItems(orderId: String, adjustments: ColorAdjustmentValues) async throws -> [OrderPhotoItem]
    func recalculateOrderPricing(orderId: String) async throws -> OrderPricingBreakdown

    func markOriginOrdersPrinted(batchOrderId: String) async throws -> [PrintOrder]

    // Services, Presets, Templates, Printers
    func listServices(kind: OrderKind?) async throws -> [ServiceItem]
    func upsertService(_ service: ServiceItem) async throws -> ServiceItem
    func listPresets() async throws -> [PrintPreset]
    func upsertPreset(_ preset: PrintPreset) async throws -> PrintPreset
    func listTemplates(category: TemplateCategory?, season: SeasonType?) async throws -> [PrintTemplate]
    func listPrinters() async throws -> [PrinterConfiguration]
    func upsertPrinter(_ printer: PrinterConfiguration) async throws -> PrinterConfiguration

    // Backup & Auto-Purge
    func performSafeSQLiteBackup(keepLastCount: Int) async throws -> URL
    func purgeDeliveredOrderArtifacts(olderThanDays: Int) async throws -> PurgeReport
}
```

---

## 3. Pricing Calculation Rules (Deterministic)

1. **Chế độ `batch` (Lượt in gom đơn nội bộ)**:
   - Khi `order.layoutMode == .batch` hoặc `order.isInternalBatchRun == true`, `customerId` bắt buộc `nil` và `totalAmountVnd = paidAmountVnd = unpaidAmountVnd = 0` để tuyệt đối không tính tiền trùng vào `Customer.outstandingDebtVnd`. Hỗ trợ `markOriginOrdersPrinted(batchOrderId:)` để chuyển trạng thái các đơn gốc có ảnh trong lượt gom sang `.printed`.
2. **Dịch vụ chính (`isAddon == false`, hỗ trợ `multi_size` & `mixed`)**:
   - Gom nhóm mọi mục ảnh tính phí (`isGiftBonusSlot == false`) theo khóa `effectiveServiceId = item.serviceItemId ?? order.primaryServiceId`.
   - Trong từng nhóm dịch vụ: tính `groupPhotoCount = sum(item.quantity)`. Nếu dịch vụ dùng `pricingUnit == .perPhoto`: áp dụng `tieredUnitPriceVnd` nếu `groupPhotoCount >= tieredPriceThreshold` (vd. `>= 50` còn `2.500 VNĐ`), ngược lại dùng `unitPriceVnd` (vd. `3.000 VNĐ`). Nếu `pricingUnit == .perSet`: tính `ceil(groupPhotoCount / defaultQuantityPerSet) * unitPriceVnd`. (Giai đoạn 2 mở rộng `.perHeightMm` / `.perVolumeCm3` trên `Order3DMetadata`).
3. **Dịch vụ gia công cộng thêm (`isAddon == true`, vd. `Ép plastic` = `2.000 VNĐ/ảnh`)**:
   - Cộng `lineTotalVnd = addon.quantity * addon.appliedUnitPriceVnd` vào `totalAmountVnd`.
4. **Công nợ khách hàng (`Customer.outstandingDebtVnd`)**:
   - Cập nhật trong cùng transaction với mọi thay đổi `PrintOrder.totalAmountVnd` hoặc `paidAmountVnd` (`unpaidAmountVnd = max(0, totalAmountVnd - paidAmountVnd)`).

---

## 4. Seed Data Bắt Buộc Khi Khởi Tạo Lần Đầu

- **5 Dịch vụ chuẩn**: `In ảnh 10x15` (`3.000`, `>=50` còn `2.500`, `A4`, `perPhoto`), `Ảnh thẻ 3x4` (`30.000/bộ 6 ảnh`, `10x15`, `perSet`), `Polaroid Mini 54x86` (`5.000`, `A4`, `perPhoto`), `Polaroid 6x9` (`5.000`, `A4`, `perPhoto`), `Ép plastic` (`2.000`, `isAddon = true`).
- **4 Bộ Preset phổ thông**: `A4 Lưới 6x9`, `Ảnh Thẻ 3x4 Tối đa A4 (49 ô - cắt chung mép)`, `Ảnh Thẻ 3x4 An toàn A4 (36 ô)`, `Polaroid Mini A4 (10 ô - 54x86 mm)`.
- **50 Mẫu khung Giáng sinh & Lễ hội** (đánh dấu `isBuiltIn = true`, trong đó 8 mẫu chủ đạo đứng đầu danh mục: `Trắng tuyết xanh băng`, `Be cây thông xanh lá nhạt`, `Kem chấm vàng lấp lánh`, `Trắng ô kẻ đỏ mảnh`, `Be sao vàng`, `Trắng kẹo gậy`, `Linen hộp quà kraft`, `Trắng sọc xanh thông`) + mẫu `Ảnh thẻ 3x4`, `Polaroid Mini`, `Photobooth 4 ảnh`.
