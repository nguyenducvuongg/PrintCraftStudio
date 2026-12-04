# SeedVR2 & Memory Arbiter

> 5 nodes · cohesion 0.40

## Key Concepts

- **SeedVR2 High-Detail Local AI Upscaling** (5 connections) — `specs/001-unified-studio-2d-mvp/spec.md`
- **Decision 5: Two-Tier Local AI Upscaler (Core ML ANE + SeedVR2 MLX) & MemoryArbiter** (3 connections) — `specs/001-unified-studio-2d-mvp/research.md`
- **Task Component: SeedVR2MLXUpscaler (T039)** (3 connections) — `specs/001-unified-studio-2d-mvp/tasks.md`
- **SeedVR2 Model Tiers (3B MLX INT8, 3B MLX FP16, 7B Q4 with VAE Tiling)** (2 connections) — `specs/001-unified-studio-2d-mvp/research.md`
- **Single Concurrent Heavy AI Task Execution Constraint** (1 connections) — `specs/001-unified-studio-2d-mvp/spec.md`

## Relationships

- [SwiftPM Architecture & Tech](SwiftPM_Architecture_&_Tech.md) (3 shared connections)
- [2D Print Flows & Color](2D_Print_Flows_&_Color.md) (2 shared connections)
- [3D Seam & Quality Gates](3D_Seam_&_Quality_Gates.md) (1 shared connections)

## Source Files

- `specs/001-unified-studio-2d-mvp/research.md`
- `specs/001-unified-studio-2d-mvp/spec.md`
- `specs/001-unified-studio-2d-mvp/tasks.md`

## Audit Trail

- EXTRACTED: 10 (100%)
- INFERRED: 0 (0%)
- AMBIGUOUS: 0 (0%)

---

*Part of the graphify knowledge wiki. See [index](index.md) to navigate.*