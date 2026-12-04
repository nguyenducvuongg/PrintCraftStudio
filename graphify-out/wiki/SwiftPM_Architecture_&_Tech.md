# SwiftPM Architecture & Tech

> 14 nodes · cohesion 0.23

## Key Concepts

- **SwiftPM Target: PrintCraftCore** (8 connections) — `specs/001-unified-studio-2d-mvp/plan.md`
- **SwiftPM Target: PrintCraftAI** (6 connections) — `specs/001-unified-studio-2d-mvp/plan.md`
- **Validation Scenario V1: Automated Core Suite (swift test --parallel)** (6 connections) — `specs/001-unified-studio-2d-mvp/quickstart.md`
- **SwiftPM Target: PrintCraft2DEngine** (5 connections) — `specs/001-unified-studio-2d-mvp/plan.md`
- **SwiftPM Target: PrintCraftApp** (5 connections) — `specs/001-unified-studio-2d-mvp/plan.md`
- **SwiftPM Target: PrintCraftShop** (5 connections) — `specs/001-unified-studio-2d-mvp/plan.md`
- **Phase 2: Foundational (T004-T012 Blocking Prerequisites)** (5 connections) — `specs/001-unified-studio-2d-mvp/tasks.md`
- **GRDB.swift SQLite WAL + FTS5 Zero-BLOB Storage** (3 connections) — `specs/001-unified-studio-2d-mvp/plan.md`
- **Task Component: MemoryArbiter Actor (T005, T008)** (3 connections) — `specs/001-unified-studio-2d-mvp/tasks.md`
- **24 GB Unified Memory & Streaming RAM Ceiling (<600 MB / <=17.5 GB)** (2 connections) — `specs/001-unified-studio-2d-mvp/plan.md`
- **Task Component: AppDatabase GRDB WAL+FTS5 (T009, T010)** (2 connections) — `specs/001-unified-studio-2d-mvp/tasks.md`
- **MLX-Swift Native Apple Silicon AI Runtime** (1 connections) — `specs/001-unified-studio-2d-mvp/plan.md`
- **Security-by-Design Pattern (No CORS *, ID Regex Whitelist, SHA-256)** (1 connections) — `specs/001-unified-studio-2d-mvp/plan.md`
- **Decision 2: Zero-BLOB SQLite WAL+FTS5, Security-Scoped Bookmarks & APFS CoW** (1 connections) — `specs/001-unified-studio-2d-mvp/research.md`

## Relationships

- [SeedVR2 & Memory Arbiter](SeedVR2_&_Memory_Arbiter.md) (3 shared connections)
- [3D Seam & Quality Gates](3D_Seam_&_Quality_Gates.md) (3 shared connections)
- [Multi-Size & Grid Solvers](Multi-Size_&_Grid_Solvers.md) (2 shared connections)
- [2D Print Flows & Color](2D_Print_Flows_&_Color.md) (2 shared connections)
- [M4 Pro Validation & Packaging](M4_Pro_Validation_&_Packaging.md) (1 shared connections)

## Source Files

- `specs/001-unified-studio-2d-mvp/plan.md`
- `specs/001-unified-studio-2d-mvp/quickstart.md`
- `specs/001-unified-studio-2d-mvp/research.md`
- `specs/001-unified-studio-2d-mvp/tasks.md`

## Audit Trail

- EXTRACTED: 22 (69%)
- INFERRED: 10 (31%)
- AMBIGUOUS: 0 (0%)

---

*Part of the graphify knowledge wiki. See [index](index.md) to navigate.*