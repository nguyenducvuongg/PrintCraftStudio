# PrintCraftShop Module

> God node · 12 connections · `specs/001-unified-studio-2d-mvp/contracts/ShopRepositoryContract.md`

**Community:** [Phase 1 TDD & MacBook Optimization](Phase_1_TDD_&_MacBook_Optimization.md)

## Connections by Relation

### implements
- GRDBShopRepository (FTS5 CRM < 100ms & Order Cloning) `EXTRACTED`
- Task 1: SwiftPM 6-Target Package & SwiftLint Setup `EXTRACTED`
- Contract: PrintCraftShop — ShopRepository & Storage Lifecycle `EXTRACTED`
- AppDatabase (GRDB SQLite WAL + FTS5 Zero-BLOB) `EXTRACTED`
- TieredPricingCalculator & ReceiptFormatter `EXTRACTED`
- SQLiteBackupService (14 Rolling Backups) & DeliveredOrderPurgeService `EXTRACTED`
- SeedDataProvider (5 Services, 4 Presets, 50 Seasonal Frames) `EXTRACTED`

### references
- [PrintCraftCore Module](PrintCraftCore_Module.md) `EXTRACTED`
- [ShopRepositoryProtocol](ShopRepositoryProtocol.md) `EXTRACTED`
- PrintCraftApp (SwiftUI + AppKit + SceneKit/Metal) `EXTRACTED`
- Phase 1: Shop Ops Core & 2D Photo Print Studio `EXTRACTED`
- SQLite 3 via GRDB.swift (WAL, foreign_keys, FTS5) `EXTRACTED`

---

*Part of the graphify knowledge wiki. See [index](index.md) to navigate.*