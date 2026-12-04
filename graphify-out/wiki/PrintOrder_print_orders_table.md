# PrintOrder (print_orders table)

> God node · 13 connections · `specs/001-unified-studio-2d-mvp/data-model.md`

**Community:** [2D Print Engine & Cut Calibration](2D_Print_Engine_&_Cut_Calibration.md)

## Connections by Relation

### implements
- Entity: PrintOrder (Unified Order) `EXTRACTED`

### rationale_for
- Batch Mode Zero-Billing & Origin Printed Propagation `EXTRACTED`

### references
- [ShopRepositoryProtocol](ShopRepositoryProtocol.md) `EXTRACTED`
- CutLineStyle Enum (marginTicks, fullThroughLines, sharedCutLines, cornerTicks) `EXTRACTED`
- ServiceItem (service_items table) `EXTRACTED`
- PrinterConfiguration (printer_configurations table) `EXTRACTED`
- PrintPreset (print_presets table) `EXTRACTED`
- PrintTemplate (print_templates table) `EXTRACTED`

### shares_data_with
- [OrderPhotoItem (order_photo_items table)](OrderPhotoItem_order_photo_items_table.md) `EXTRACTED`
- Customer (customers table) `EXTRACTED`
- Order3DMetadata (order_3d_metadata Phase 2/3 seam table) `EXTRACTED`
- OrderAddonItem (order_addon_items table) `EXTRACTED`
- OrderIDValidator & Directory Sandbox Boundary `EXTRACTED`

---

*Part of the graphify knowledge wiki. See [index](index.md) to navigate.*