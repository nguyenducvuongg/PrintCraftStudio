# 2D Print Engine & Cut Calibration

> 38 nodes · cohesion 0.08

## Key Concepts

- **PrintOrder (print_orders table)** (13 connections) — `specs/001-unified-studio-2d-mvp/data-model.md`
- **ShopRepositoryProtocol** (11 connections) — `specs/001-unified-studio-2d-mvp/contracts/ShopRepositoryContract.md`
- **OrderPhotoItem (order_photo_items table)** (10 connections) — `specs/001-unified-studio-2d-mvp/data-model.md`
- **CutLineStyle Enum (marginTicks, fullThroughLines, sharedCutLines, cornerTicks)** (9 connections) — `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- **ServiceItem (service_items table)** (6 connections) — `specs/001-unified-studio-2d-mvp/data-model.md`
- **Customer (customers table)** (5 connections) — `specs/001-unified-studio-2d-mvp/data-model.md`
- **PrinterConfiguration (printer_configurations table)** (5 connections) — `specs/001-unified-studio-2d-mvp/data-model.md`
- **PrintPreset (print_presets table)** (5 connections) — `specs/001-unified-studio-2d-mvp/data-model.md`
- **PrintTemplate (print_templates table)** (5 connections) — `specs/001-unified-studio-2d-mvp/data-model.md`
- **SQLite 3 via GRDB.swift (WAL, foreign_keys, FTS5)** (5 connections) — `specs/001-unified-studio-2d-mvp/data-model.md`
- **US6: Kanban Orders, Customer CRM, Tiered Pricing, Presets & Local Storage Optimization** (5 connections) — `specs/001-unified-studio-2d-mvp/spec.md`
- **ImageProcessingPipelineProtocol** (3 connections) — `specs/001-unified-studio-2d-mvp/contracts/RenderAndPrintContract.md`
- **Deterministic Service Grouping, Tiered & Add-on Pricing** (3 connections) — `specs/001-unified-studio-2d-mvp/contracts/ShopRepositoryContract.md`
- **First-Launch Seed Catalog (5 Services, 4 Presets, 50+ Templates)** (3 connections) — `specs/001-unified-studio-2d-mvp/contracts/ShopRepositoryContract.md`
- **Order3DMetadata (order_3d_metadata Phase 2/3 seam table)** (3 connections) — `specs/001-unified-studio-2d-mvp/data-model.md`
- **OrderAddonItem (order_addon_items table)** (3 connections) — `specs/001-unified-studio-2d-mvp/data-model.md`
- **Zero-BLOB Storage Rule (Security-Scoped Bookmarks & APFS)** (3 connections) — `specs/001-unified-studio-2d-mvp/data-model.md`
- **GRDB.swift SQLite WAL + FTS5 Zero-BLOB Storage** (3 connections) — `specs/001-unified-studio-2d-mvp/plan.md`
- **DirectPrintServiceProtocol** (2 connections) — `specs/001-unified-studio-2d-mvp/contracts/RenderAndPrintContract.md`
- **OrderIDValidator & Directory Sandbox Boundary** (2 connections) — `specs/001-unified-studio-2d-mvp/contracts/ShopRepositoryContract.md`
- **Security-Scoped Bookmark & ~20 KB HEIC Thumbnail Lifecycle** (2 connections) — `specs/001-unified-studio-2d-mvp/contracts/ShopRepositoryContract.md`
- **SwiftPM Target: PrintCraftShop** (2 connections) — `specs/001-unified-studio-2d-mvp/plan.md`
- **Entity: Customer (CRM)** (2 connections) — `specs/001-unified-studio-2d-mvp/spec.md`
- **Entity: OrderPhotoItem** (2 connections) — `specs/001-unified-studio-2d-mvp/spec.md`
- **Entity: PrintOrder (Unified Order)** (2 connections) — `specs/001-unified-studio-2d-mvp/spec.md`
- *... and 13 more nodes in this community*

## Relationships

- [Manual Cut Guides & Layout Specs](Manual_Cut_Guides_&_Layout_Specs.md) (4 shared connections)
- [Phase 1 TDD & MacBook Optimization](Phase_1_TDD_&_MacBook_Optimization.md) (3 shared connections)
- [Layout Solvers & Batch Rules](Layout_Solvers_&_Batch_Rules.md) (3 shared connections)
- [Master Roadmap & Gemini Creative](Master_Roadmap_&_Gemini_Creative.md) (2 shared connections)
- [Design Architecture & Apple HIG](Design_Architecture_&_Apple_HIG.md) (2 shared connections)
- [SeedVR2 & Memory Arbiter](SeedVR2_&_Memory_Arbiter.md) (2 shared connections)
- [Model Hub & AI Safety](Model_Hub_&_AI_Safety.md) (1 shared connections)

## Source Files

- `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- `specs/001-unified-studio-2d-mvp/contracts/RenderAndPrintContract.md`
- `specs/001-unified-studio-2d-mvp/contracts/ShopRepositoryContract.md`
- `specs/001-unified-studio-2d-mvp/data-model.md`
- `specs/001-unified-studio-2d-mvp/plan.md`
- `specs/001-unified-studio-2d-mvp/research.md`
- `specs/001-unified-studio-2d-mvp/spec.md`
- `specs/001-unified-studio-2d-mvp/tasks.md`

## Audit Trail

- EXTRACTED: 68 (92%)
- INFERRED: 6 (8%)
- AMBIGUOUS: 0 (0%)

---

*Part of the graphify knowledge wiki. See [index](index.md) to navigate.*