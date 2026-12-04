# Manual Cut Guides & Layout Specs

> 20 nodes · cohesion 0.11

## Key Concepts

- **PdfExportServiceProtocol** (6 connections) — `specs/001-unified-studio-2d-mvp/contracts/RenderAndPrintContract.md`
- **LayoutResult** (5 connections) — `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- **LayoutSheetConfiguration** (4 connections) — `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- **LayoutSolverProtocol** (4 connections) — `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- **Dual-Tone Manual Cut Marks & Outer-Margin Cut Labels Guarantee** (3 connections) — `specs/001-unified-studio-2d-mvp/contracts/RenderAndPrintContract.md`
- **US3: 300 DPI PDF Export, 1:1 Direct Print, 4-Edge Margin Calibration & ICC Color** (3 connections) — `specs/001-unified-studio-2d-mvp/spec.md`
- **CutLineContrastMode Enum (darkGray, highContrastDualTone)** (2 connections) — `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- **CutMarkSegmentMm & CutMarkSegmentKind** (2 connections) — `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- **LayoutSheet (with straightCutLineCount)** (2 connections) — `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- **PlacedPhotoSlot** (2 connections) — `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- **Entity: PrinterConfiguration** (2 connections) — `specs/001-unified-studio-2d-mvp/spec.md`
- **Phase 5: US3 Implementation (T025-T030 PDF 300 DPI, Direct Print & ICC)** (2 connections) — `specs/001-unified-studio-2d-mvp/tasks.md`
- **Task Component: StreamingPdfExporter (T026, T028)** (2 connections) — `specs/001-unified-studio-2d-mvp/tasks.md`
- **Empty-Slot Gift Suggestion Rule** (1 connections) — `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- **Oversize Item Guard** (1 connections) — `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- **Millimeter Physical Coordinate Standard (<=0.01 mm, 72/25.4 pt/mm)** (1 connections) — `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- **Polaroid Mini & 6x9 Inset Border Guarantee** (1 connections) — `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- **ColorSync ICC Soft Proofing & sRGB/CMYK Output** (1 connections) — `specs/001-unified-studio-2d-mvp/contracts/RenderAndPrintContract.md`
- **Streaming Thumbnail Decode & < 600 MB Memory Bound** (1 connections) — `specs/001-unified-studio-2d-mvp/contracts/RenderAndPrintContract.md`
- **Decision 4: Streaming 300 DPI PDF, ColorSync ICC Soft Proofing & 1:1 NSPrintOperation** (1 connections) — `specs/001-unified-studio-2d-mvp/research.md`

## Relationships

- [2D Print Engine & Cut Calibration](2D_Print_Engine_&_Cut_Calibration.md) (4 shared connections)

## Source Files

- `specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md`
- `specs/001-unified-studio-2d-mvp/contracts/RenderAndPrintContract.md`
- `specs/001-unified-studio-2d-mvp/research.md`
- `specs/001-unified-studio-2d-mvp/spec.md`
- `specs/001-unified-studio-2d-mvp/tasks.md`

## Audit Trail

- EXTRACTED: 25 (100%)
- INFERRED: 0 (0%)
- AMBIGUOUS: 0 (0%)

---

*Part of the graphify knowledge wiki. See [index](index.md) to navigate.*