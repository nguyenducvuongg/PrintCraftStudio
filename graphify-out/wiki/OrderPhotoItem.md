# OrderPhotoItem

> God node · 13 connections · `specs/001-unified-studio-2d-mvp/data-model.md`

**Community:** [2D Layout & Bin Packing](2D_Layout_&_Bin_Packing.md)

## Connections by Relation

### rationale_for
- Zero-BLOB Storage Rule `EXTRACTED`
- Security-Scoped Bookmark & ~20 KB HEIC Thumbnail Lifecycle `EXTRACTED`

### references
- [PrintOrder](PrintOrder.md) `EXTRACTED`
- [ShopRepositoryProtocol](ShopRepositoryProtocol.md) `EXTRACTED`
- LayoutSolverProtocol `EXTRACTED`
- PdfExportServiceProtocol `EXTRACTED`
- ImageProcessingPipelineProtocol `EXTRACTED`
- PrintTemplate `EXTRACTED`
- ServiceItem `EXTRACTED`

### shares_data_with
- ImageUpscalerProtocol & UpscaleRequest `INFERRED`
- Empty-Slot Gift Suggestion Rule `INFERRED`
- 200 DPI Blurry Warning Threshold `EXTRACTED`
- PdfExtractionServiceProtocol `INFERRED`

---

*Part of the graphify knowledge wiki. See [index](index.md) to navigate.*