# OrderPhotoItem (order_photo_items table)

> God node · 10 connections · `specs/001-unified-studio-2d-mvp/data-model.md`

**Community:** [2D Print Engine & Cut Calibration](2D_Print_Engine_&_Cut_Calibration.md)

## Connections by Relation

### implements
- Entity: OrderPhotoItem `EXTRACTED`

### rationale_for
- Zero-BLOB Storage Rule (Security-Scoped Bookmarks & APFS) `EXTRACTED`
- Security-Scoped Bookmark & ~20 KB HEIC Thumbnail Lifecycle `EXTRACTED`

### references
- [ShopRepositoryProtocol](ShopRepositoryProtocol.md) `EXTRACTED`
- ServiceItem (service_items table) `EXTRACTED`
- PrintTemplate (print_templates table) `EXTRACTED`

### shares_data_with
- [PrintOrder (print_orders table)](PrintOrder_print_orders_table.md) `EXTRACTED`
- ImageUpscalerProtocol & UpscaleRequest `INFERRED`
- LayoutSolverProtocol `EXTRACTED`
- ImageProcessingPipelineProtocol `EXTRACTED`

---

*Part of the graphify knowledge wiki. See [index](index.md) to navigate.*