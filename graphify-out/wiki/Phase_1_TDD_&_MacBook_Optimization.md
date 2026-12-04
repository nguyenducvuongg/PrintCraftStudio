# Phase 1 TDD & MacBook Optimization

> 47 nodes · cohesion 0.09

## Key Concepts

- **Task 14: PrintCraftApp Apple HIG SwiftUI/AppKit Views (Light/Dark + VI/EN)** (16 connections) — `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- **PrintCraft2DEngine Module** (15 connections) — `docs/superpowers/specs/2026-12-05-printcraft-studio-design.md`
- **PrintCraftCore Module** (12 connections) — `specs/001-unified-studio-2d-mvp/contracts/AIEnhancementContract.md`
- **PrintCraftShop Module** (12 connections) — `specs/001-unified-studio-2d-mvp/contracts/ShopRepositoryContract.md`
- **CutMarksGenerator (marginTicks, fullThroughLines, sharedCutLines, cornerTicks, Dual-Tone & Margin Labels)** (9 connections) — `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- **PrintCraftAI Module** (9 connections) — `specs/001-unified-studio-2d-mvp/contracts/AIEnhancementContract.md`
- **PrintCraft3DBridge Module** (8 connections) — `docs/superpowers/specs/2026-12-05-printcraft-studio-design.md`
- **PrintCraftApp (SwiftUI + AppKit + SceneKit/Metal)** (8 connections) — `docs/superpowers/specs/2026-12-05-printcraft-studio-design.md`
- **Task 2: Canonical Domain Models, Enums & Field Validation** (6 connections) — `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- **GRDBShopRepository (FTS5 CRM < 100ms & Order Cloning)** (6 connections) — `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- **Task 1: SwiftPM 6-Target Package & SwiftLint Setup** (6 connections) — `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- **AppPreferences (AppearanceMode, AppLanguage vi-default, GeminiConnectorMode, CloudPrivacyConsent)** (5 connections) — `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- **CalibrationTestSheetGenerator & DirectPrintManager (1:1 NSPrintOperation)** (5 connections) — `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- **MemoryArbiter Actor (<= 17.5 GB Budget on 24 GB Unified Memory)** (5 connections) — `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- **StreamingPdfExporter (300 DPI <= 120s, < 600 MB RAM)** (5 connections) — `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- **Principle IV: Security-by-Design (Hardened Against External Code Risks)** (5 connections) — `.specify/memory/constitution.md`
- **Principle III: Zero-BLOB Storage & MacBook Memory Discipline** (5 connections) — `.specify/memory/constitution.md`
- **FastBatchCoreMLUpscaler, SeedVR2MLXUpscaler & LabColorMatcher** (4 connections) — `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- **AppDatabase (GRDB SQLite WAL + FTS5 Zero-BLOB)** (4 connections) — `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- **GeometryTypes (mm/pt Conversion & Bleed Clamping)** (4 connections) — `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- **Localizable.xcstrings (Vietnamese Default sourceLanguage & English)** (4 connections) — `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- **MacBookResourceMonitor (ProcessInfo.thermalState, MemoryPressure & LowPowerMode Throttling)** (4 connections) — `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- **ModelCatalog & Sha256VerifiedDownloader** (4 connections) — `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- **MultiSizeMaxRectsSolver (76-91% Utilization & Guillotine Corridors)** (4 connections) — `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- **Review Focus #6: Optimal Manual Cut Guides, Custom Paper & White Paper #FFFFFF in Dark Mode** (4 connections) — `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- *... and 22 more nodes in this community*

## Relationships

- [Design Architecture & Apple HIG](Design_Architecture_&_Apple_HIG.md) (10 shared connections)
- [Master Roadmap & Gemini Creative](Master_Roadmap_&_Gemini_Creative.md) (9 shared connections)
- [2D Print Engine & Cut Calibration](2D_Print_Engine_&_Cut_Calibration.md) (3 shared connections)
- [Layout Solvers & Batch Rules](Layout_Solvers_&_Batch_Rules.md) (2 shared connections)
- [Model Hub & AI Safety](Model_Hub_&_AI_Safety.md) (2 shared connections)
- [Full form3d Parity & 3D Manifold](Full_form3d_Parity_&_3D_Manifold.md) (1 shared connections)
- [SeedVR2 & Memory Arbiter](SeedVR2_&_Memory_Arbiter.md) (1 shared connections)

## Source Files

- `.specify/memory/constitution.md`
- `docs/ROADMAP.md`
- `docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md`
- `docs/superpowers/specs/2026-12-05-printcraft-studio-design.md`
- `specs/001-unified-studio-2d-mvp/contracts/AIEnhancementContract.md`
- `specs/001-unified-studio-2d-mvp/contracts/ShopRepositoryContract.md`

## Audit Trail

- EXTRACTED: 102 (84%)
- INFERRED: 20 (16%)
- AMBIGUOUS: 0 (0%)

---

*Part of the graphify knowledge wiki. See [index](index.md) to navigate.*