# PrintCraft2DEngine Module

> God node · 15 connections · `docs/superpowers/specs/2026-12-05-printcraft-studio-design.md`

**Community:** [Phase 1 TDD & MacBook Optimization](Phase_1_TDD_&_MacBook_Optimization.md)

## Connections by Relation

### implements
- CutMarksGenerator (marginTicks, fullThroughLines, sharedCutLines, cornerTicks, Dual-Tone & Margin Labels) `EXTRACTED`
- Task 1: SwiftPM 6-Target Package & SwiftLint Setup `EXTRACTED`
- CalibrationTestSheetGenerator & DirectPrintManager (1:1 NSPrintOperation) `EXTRACTED`
- StreamingPdfExporter (300 DPI <= 120s, < 600 MB RAM) `EXTRACTED`
- GeometryTypes (mm/pt Conversion & Bleed Clamping) `EXTRACTED`
- MultiSizeMaxRectsSolver (76-91% Utilization & Guillotine Corridors) `EXTRACTED`
- BasicLayoutSolvers (Grid, Repeat, Single, Batch) `EXTRACTED`
- Task 10: Intake, DPI, Non-Destructive CoreImage Metal, ColorSync & PDF Extractor `EXTRACTED`
- SpecializedTemplateSolver (ID 3x4, Polaroid Mini, Photobooth) `EXTRACTED`
- SeasonalFrameBundle (50 Seasonal Frames) `EXTRACTED`

### references
- PrintCraftApp (SwiftUI + AppKit + SceneKit/Metal) `EXTRACTED`
- Phase 1: Shop Ops Core & 2D Photo Print Studio `EXTRACTED`
- Contract: PrintCraft2DEngine — Layout & Bin Packing Engine `EXTRACTED`
- Contract: PrintCraft2DEngine — Image Processing, PDF Extraction, ColorSync & Printing `EXTRACTED`
- SwiftPM Target: PrintCraft2DEngine `EXTRACTED`

---

*Part of the graphify knowledge wiki. See [index](index.md) to navigate.*