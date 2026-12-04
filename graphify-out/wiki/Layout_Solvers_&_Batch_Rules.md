# Layout Solvers & Batch Rules

> 13 nodes · cohesion 0.15

## Key Concepts

- **Six Layout Modes (grid, repeat, single, multi_size, collage, batch)** (4 connections) — `specs/001-unified-studio-2d-mvp/spec.md`
- **Contract: PrintCraft2DEngine — Layout & Bin Packing Engine** (3 connections) — `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- **Manual Cutting Optimization & Custom Dimensions Rules** (3 connections) — `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- **Manual Cutting Optimization & 4 Cut-Line Styles (FR-006)** (3 connections) — `specs/001-unified-studio-2d-mvp/spec.md`
- **US2: 6-Mode Auto Layout, Multi-Size Paper Optimization, Manual Cutting & 1,000-Photo Batch** (3 connections) — `specs/001-unified-studio-2d-mvp/spec.md`
- **Phase 4: US2 Implementation (T019-T024 Layout Solvers, CutMarks & 1,000-Photo Batch)** (3 connections) — `specs/001-unified-studio-2d-mvp/tasks.md`
- **Repeat, Single, Collage & Batch Layout Modes** (2 connections) — `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- **Batch Mode Zero-Billing & Origin Printed Propagation** (2 connections) — `specs/001-unified-studio-2d-mvp/contracts/ShopRepositoryContract.md`
- **SwiftPM Target: PrintCraft2DEngine** (2 connections) — `specs/001-unified-studio-2d-mvp/plan.md`
- **Decision 3: Deterministic Grid & MaxRects-BSSF + Guillotine Strip Alignment** (2 connections) — `specs/001-unified-studio-2d-mvp/research.md`
- **Task Component: CutMarksGenerator & Manual Cut-Line Styles (T019, T021)** (2 connections) — `specs/001-unified-studio-2d-mvp/tasks.md`
- **Grid Layout Mode & Bleed Clamping** (1 connections) — `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- **Multi-Size MaxRects-BSSF + Guillotine Strip Pass (76%–91% Utilization)** (1 connections) — `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`

## Relationships

- [2D Print Engine & Cut Calibration](2D_Print_Engine_&_Cut_Calibration.md) (3 shared connections)
- [Phase 1 TDD & MacBook Optimization](Phase_1_TDD_&_MacBook_Optimization.md) (2 shared connections)
- [Design Architecture & Apple HIG](Design_Architecture_&_Apple_HIG.md) (1 shared connections)
- [SeedVR2 & Memory Arbiter](SeedVR2_&_Memory_Arbiter.md) (1 shared connections)

## Source Files

- `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- `specs/001-unified-studio-2d-mvp/contracts/ShopRepositoryContract.md`
- `specs/001-unified-studio-2d-mvp/plan.md`
- `specs/001-unified-studio-2d-mvp/research.md`
- `specs/001-unified-studio-2d-mvp/spec.md`
- `specs/001-unified-studio-2d-mvp/tasks.md`

## Audit Trail

- EXTRACTED: 15 (79%)
- INFERRED: 4 (21%)
- AMBIGUOUS: 0 (0%)

---

*Part of the graphify knowledge wiki. See [index](index.md) to navigate.*