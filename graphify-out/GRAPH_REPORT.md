# Graph Report - 2-3D_printer_project  (2026-12-05)

## Corpus Check
- Corpus is ~48,808 words - fits in a single context window. You may not need a graph.

## Summary
- 375 nodes · 587 edges · 16 communities (14 shown, 2 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 59 edges (avg confidence: 0.9)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- Phase 1 TDD & MacBook Optimization
- Master Roadmap & Gemini Creative
- Spec-Kit Shell Helpers
- 2D Print Engine & Cut Calibration
- SeedVR2 & Memory Arbiter
- Design Architecture & Apple HIG
- Spec-Kit Markdown Parser
- Spec-Kit Workflow Config
- Manual Cut Guides & Layout Specs
- Full form3d Parity & 3D Manifold
- Spec-Kit Review Gates
- Spec-Kit Templates & Constitution
- Layout Solvers & Batch Rules
- Model Hub & AI Safety
- PDF Vector Extraction

## God Nodes (most connected - your core abstractions)
1. `Task 14: PrintCraftApp Apple HIG SwiftUI/AppKit Views (Light/Dark + VI/EN)` - 16 edges
2. `PrintCraft2DEngine Module` - 15 edges
3. `PrintOrder (print_orders table)` - 13 edges
4. `PrintCraftShop Module` - 12 edges
5. `PrintCraftCore Module` - 12 edges
6. `create-new-feature.sh script` - 11 edges
7. `ShopRepositoryProtocol` - 11 edges
8. `PrintCraft Studio Constitution (v1.1.0)` - 11 edges
9. `steps` - 10 edges
10. `OrderPhotoItem (order_photo_items table)` - 10 edges

## Surprising Connections (you probably didn't know these)
- `Task 13: PrintCraft3DBridge Seam (Seam3DProtocols & OpenSourceMacOS3DModelCatalog)` --implements--> `Principle VI: Honest Capability Boundaries & Knowledge Graph Currency`  [INFERRED]
  docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md → .specify/memory/constitution.md
- `Custom Dimensions & Optimal Manual Hand-Cut Guides (4 Styles + Dual-Tone + Margin Labels)` --references--> `CutLineStyle Enum (marginTicks, fullThroughLines, sharedCutLines, cornerTicks)`  [INFERRED]
  docs/superpowers/specs/2026-12-05-printcraft-studio-design.md → specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md
- `PrintCraft Studio Unified macOS App` --implements--> `Principle II: Strict Modularity & Phased Delivery`  [INFERRED]
  docs/superpowers/specs/2026-12-05-printcraft-studio-design.md → .specify/memory/constitution.md
- `100% form3d Parity & Security Hardening Table` --implements--> `Principle IV: Security-by-Design (Hardened Against External Code Risks)`  [INFERRED]
  docs/ROADMAP.md → .specify/memory/constitution.md
- `CalibrationTestSheetGenerator & DirectPrintManager (1:1 NSPrintOperation)` --implements--> `Principle V: Test-Driven Quality & Physical Print Fidelity`  [INFERRED]
  docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md → .specify/memory/constitution.md

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Unified Memory Arbiter & Multi-Tier AI Runtime Ecosystem** — specs_001_unified_studio_2d_mvp_contracts_aienhancementcontract_memoryarbiter, specs_001_unified_studio_2d_mvp_contracts_aienhancementcontract_imageupscalerprotocol, specs_001_unified_studio_2d_mvp_contracts_future3dseamcontract_generation3dworkerprotocol, specs_001_unified_studio_2d_mvp_data_model_installedaimodel [EXTRACTED 1.00]
- **24 GB Unified Memory & Storage Discipline Mechanisms** — specs_001_unified_studio_2d_mvp_research_zero_blob_bookmarks, specs_001_unified_studio_2d_mvp_research_streaming_pdf_colorsync_print, specs_001_unified_studio_2d_mvp_research_two_tier_ai_memory_arbiter [INFERRED 0.85]
- **Spec-Kit Workflow Document Templates** — specify_templates_constitution_template_document, specify_templates_spec_template_document, specify_templates_plan_template_document, specify_templates_tasks_template_document, specify_templates_checklist_template_document [INFERRED 0.85]
- **PrintCraft Studio 6-Module SwiftPM Architecture** — docs_superpowers_specs_2026_12_05_printcraft_studio_design_module_printcraft_app, docs_superpowers_specs_2026_12_05_printcraft_studio_design_module_printcraft_2d_engine, specs_001_unified_studio_2d_mvp_contracts_shoprepositorycontract_printcraftshop_module, specs_001_unified_studio_2d_mvp_contracts_aienhancementcontract_printcraftai_module, docs_superpowers_specs_2026_12_05_printcraft_studio_design_module_printcraft_3d_bridge, specs_001_unified_studio_2d_mvp_contracts_aienhancementcontract_printcraftcore [EXTRACTED 1.00]
- **Phase 1 Zero-BLOB, MemoryArbiter, ResourceMonitor & 1:1 Streaming Print Pipeline** — docs_superpowers_plans_2026_12_05_phase1_2d_studio_and_shop_core_memory_arbiter, docs_superpowers_plans_2026_12_05_phase1_2d_studio_and_shop_core_macbook_resource_monitor, docs_superpowers_plans_2026_12_05_phase1_2d_studio_and_shop_core_security_scoped_bookmark_service, docs_superpowers_plans_2026_12_05_phase1_2d_studio_and_shop_core_streaming_pdf_exporter, docs_superpowers_plans_2026_12_05_phase1_2d_studio_and_shop_core_direct_print_and_calibration, docs_superpowers_plans_2026_12_05_phase1_2d_studio_and_shop_core_ai_upscalers [EXTRACTED 1.00]
- **Four-Phase PrintCraft Studio Roadmap Progression** — docs_roadmap_phase1_2d_studio, docs_roadmap_phase2_gemini_and_3d_studio, docs_roadmap_phase3_manifold_print_prep, docs_roadmap_phase4_macbook_polish_notarize [EXTRACTED 1.00]
- **Manual Cutting Optimization & Dual-Tone Cut-Mark System** — specs_001_unified_studio_2d_mvp_spec_manual_cutting_optimization, specs_001_unified_studio_2d_mvp_contracts_layoutenginecontract_cutlinestyle, specs_001_unified_studio_2d_mvp_contracts_layoutenginecontract_cutlinecontrastmode, specs_001_unified_studio_2d_mvp_contracts_layoutenginecontract_manual_cutting_optimization, specs_001_unified_studio_2d_mvp_contracts_renderandprintcontract_manual_cut_marks_and_margin_labels [EXTRACTED 1.00]
- **Phase 2 Gemini Creative & Full form3d 3D Studio Parity Seam** — specs_001_unified_studio_2d_mvp_contracts_future3dseamcontract_geminicreativestudioprotocol, specs_001_unified_studio_2d_mvp_contracts_future3dseamcontract_printstylepreset, specs_001_unified_studio_2d_mvp_contracts_future3dseamcontract_studio3dstep, specs_001_unified_studio_2d_mvp_contracts_future3dseamcontract_turnaroundsheetcalibration, specs_001_unified_studio_2d_mvp_contracts_future3dseamcontract_viewportshadingmode, specs_001_unified_studio_2d_mvp_contracts_future3dseamcontract_generation3dworkerprotocol [EXTRACTED 1.00]
- **macOS Native Light/Dark White-Paper, VI/EN Bilingual & Laptop Thermal/Power Discipline** — specs_001_unified_studio_2d_mvp_spec_fr_018_theme_and_bilingual_ui, specs_001_unified_studio_2d_mvp_spec_fr_019_laptop_thermal_battery_discipline, specs_001_unified_studio_2d_mvp_data_model_apppreferences, specs_001_unified_studio_2d_mvp_plan_macbook_resource_monitor, specs_001_unified_studio_2d_mvp_plan_localizable_xcstrings, specs_001_unified_studio_2d_mvp_plan_canvas1to1view_white_paper [EXTRACTED 1.00]

## Communities (16 total, 2 thin omitted)

### Community 0 - "Phase 1 TDD & MacBook Optimization"
Cohesion: 0.09
Nodes (34): FastBatchCoreMLUpscaler, SeedVR2MLXUpscaler & LabColorMatcher, APFSCoWHelper (Darwin.clonefile), AppDatabase (GRDB SQLite WAL + FTS5 Zero-BLOB), AppPreferences (AppearanceMode, AppLanguage vi-default, GeminiConnectorMode, CloudPrivacyConsent), BasicLayoutSolvers (Grid, Repeat, Single, Batch), CutMarksGenerator (marginTicks, fullThroughLines, sharedCutLines, cornerTicks, Dual-Tone & Margin Labels), CalibrationTestSheetGenerator & DirectPrintManager (1:1 NSPrintOperation), Task 2: Canonical Domain Models, Enums & Field Validation (+26 more)

### Community 1 - "Master Roadmap & Gemini Creative"
Cohesion: 0.07
Nodes (36): Custom Paper/Frame Dimensions & Optimal Manual Cut Guides (CutLineStyle + Guillotine Corridors), PrintCraft Studio Master Roadmap (4 Phases), 100% form3d Parity & Security Hardening Table, Gemini Creative Studio Auth (Google One AI Pro agy CLI + Keychain API Key + Opt-in Privacy Gate), M1.1: Core SwiftPM Foundation, Zero-BLOB SQLite & MemoryArbiter, M1.2: 6-Mode 2D Layout Engine, Custom Dimensions & Optimal Manual Cut Guides, M1.3: Metal CoreImage, Vector PDF Extraction, ColorSync ICC, Streaming 300 DPI PDF & 1:1 Print, M1.4: Specialized 3x4/Polaroid/Photobooth Templates, 50 Seasonal Frames & 2-Tier SeedVR2 AI (+28 more)

### Community 2 - "Spec-Kit Shell Helpers"
Cohesion: 0.11
Nodes (30): check-prerequisites.sh script, check_dir(), check_file(), find_specify_root(), format_speckit_command(), get_current_branch(), get_feature_paths(), get_invoke_separator() (+22 more)

### Community 3 - "2D Print Engine & Cut Calibration"
Cohesion: 0.08
Nodes (31): CutLineStyle Enum (marginTicks, fullThroughLines, sharedCutLines, cornerTicks), 3x4 ID Photo Presets (49-up & 36-up A4, 10-up 10x15), DirectPrintServiceProtocol, 200 DPI Blurry Warning Threshold, ImageProcessingPipelineProtocol, Deterministic Service Grouping, Tiered & Add-on Pricing, First-Launch Seed Catalog (5 Services, 4 Presets, 50+ Templates), ShopRepositoryProtocol (+23 more)

### Community 4 - "SeedVR2 & Memory Arbiter"
Cohesion: 0.06
Nodes (24): Tier 1: fastBatch (Core ML ANE), ImageUpscalerProtocol & UpscaleRequest, MemoryArbiter Actor, Tier 2: seedVR2Restore (MLX-Swift Native), Localizable.xcstrings (Vietnamese-Default & English String Catalog), MacBookResourceMonitor (Thermal, Memory Pressure & Battery Throttling), MLX-Swift Native Apple Silicon AI Runtime, SwiftPM Target: PrintCraftAI (+16 more)

### Community 5 - "Design Architecture & Apple HIG"
Cohesion: 0.09
Nodes (23): Phase 1 Implementation Plan (2D Photo Print Studio & Shop Ops Core), Builder Implementation Delegation Boundaries, PrintCraft Studio Master Design Document, Apple HIG NavigationSplitView Light/Dark (#FFFFFF Paper) & VI/EN Localization, Custom Dimensions & Optimal Manual Hand-Cut Guides (4 Styles + Dual-Tone + Margin Labels), Phase 1: Shop Ops Core & 2D Photo Print Studio, PrintCraft Studio Unified macOS App, PrintCraft Studio Constitution (v1.1.0) (+15 more)

### Community 6 - "Spec-Kit Markdown Parser"
Cohesion: 0.13
Nodes (8): _anchor(), _link_labels(), _main(), replace_section(), SectionCandidate, SectionDiagnostic, SectionReplacementError, validate_section_selector()

### Community 7 - "Spec-Kit Workflow Config"
Cohesion: 0.09
Nodes (22): args, any, requires, integrations, speckit_version, schema_version, steps, command (+14 more)

### Community 8 - "Manual Cut Guides & Layout Specs"
Cohesion: 0.11
Nodes (12): CutLineContrastMode Enum (darkGray, highContrastDualTone), CutMarkSegmentMm & CutMarkSegmentKind, LayoutResult, LayoutSheet (with straightCutLineCount), LayoutSheetConfiguration, LayoutSolverProtocol, PlacedPhotoSlot, PdfExportServiceProtocol (+4 more)

### Community 9 - "Full form3d Parity & 3D Manifold"
Cohesion: 0.11
Nodes (13): Generation3DWorkerProtocol, MeshPrintPrepProtocol, PartSplitRequest, ConnectorKind & JointKind, Model3DEngineKind Enum, Phase 2 3D Pipeline Recommendations (Watertight STL/3MF & TLS Colab Tunnel), Studio3DStep Enum (5-Step form3d Studio Pipeline), TurnaroundSheetCalibration Struct (Gutter-Valley Crosshair & Quick Swap L/R), ViewportShadingMode & OrthoCameraView Enums (120Hz 3D Viewport), SwiftPM Target: PrintCraft3DBridge (Phase 2/3 Seam) (+5 more)

### Community 10 - "Spec-Kit Review Gates"
Cohesion: 0.13
Nodes (15): inputs, integration, spec, speckit_review_plan_verdict, speckit_review_spec_verdict, default, prompt, type (+7 more)

### Community 11 - "Spec-Kit Templates & Constitution"
Cohesion: 0.22
Nodes (7): Requirements Checklist Template, Project Constitution Template, Implementation Plan Template, Spec-Kit Feature Documentation Layout, Feature Specification Template, Functional Requirements, Key Entities & Measurable Outcomes, Task List Template

### Community 12 - "Layout Solvers & Batch Rules"
Cohesion: 0.15
Nodes (7): Repeat, Single, Collage & Batch Layout Modes, Contract: PrintCraft2DEngine — Layout & Bin Packing Engine, Grid Layout Mode & Bleed Clamping, SwiftPM Target: PrintCraft2DEngine, US2: 6-Mode Auto Layout, Multi-Size Paper Optimization, Manual Cutting & 1,000-Photo Batch, Task Component: CutMarksGenerator & Manual Cut-Line Styles (T019, T021), Phase 4: US2 Implementation (T019-T024 Layout Solvers, CutMarks & 1,000-Photo Batch)

### Community 13 - "Model Hub & AI Safety"
Cohesion: 0.18
Nodes (9): AIModelHubProtocol, Contract: PrintCraftAI — MemoryArbiter, AI Upscaling & Model Hub, InstalledAIModel (installed_ai_models table), Entity: InstalledAIModel, Unified Model Hub (Open AI Model Center), SeedVR2 High-Detail Local AI Upscaling, US5: Non-Destructive Editing, Vector PDF Extraction, Blurry Warning & Local AI Upscaling, Phase 7: US5 Implementation (T035-T041 Non-Destructive Edits & AI Upscalers) (+1 more)

## Knowledge Gaps
- **40 isolated node(s):** `Phase 0 Research & Architectural Decisions (research.md)`, `Spec-Kit Feature Documentation Layout`, `Functional Requirements, Key Entities & Measurable Outcomes`, `Tier 1: fastBatch (Core ML ANE)`, `Legacy Architecture Reference: form3d` (+35 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 123 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **2 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `PrintCraftShop Module` connect `Phase 1 TDD & MacBook Optimization` to `2D Print Engine & Cut Calibration`, `Design Architecture & Apple HIG`?**
  _High betweenness centrality (0.087) - this node is a cross-community bridge._
- **What connects `Phase 0 Research & Architectural Decisions (research.md)`, `Spec-Kit Feature Documentation Layout`, `Functional Requirements, Key Entities & Measurable Outcomes` to the rest of the system?**
  _40 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Phase 1 TDD & MacBook Optimization` be split into smaller, more focused modules?**
  _Cohesion score 0.08695652173913043 - nodes in this community are weakly interconnected._
- **Why does `ShopRepositoryProtocol` connect `2D Print Engine & Cut Calibration` to `Phase 1 TDD & MacBook Optimization`?**
  _High betweenness centrality (0.078) - this node is a cross-community bridge._
- **Should `Master Roadmap & Gemini Creative` be split into smaller, more focused modules?**
  _Cohesion score 0.06666666666666667 - nodes in this community are weakly interconnected._
- **Why does `CutLineStyle Enum (marginTicks, fullThroughLines, sharedCutLines, cornerTicks)` connect `2D Print Engine & Cut Calibration` to `Phase 1 TDD & MacBook Optimization`, `Master Roadmap & Gemini Creative`, `Design Architecture & Apple HIG`, `Manual Cut Guides & Layout Specs`, `Layout Solvers & Batch Rules`?**
  _High betweenness centrality (0.066) - this node is a cross-community bridge._
- **Should `Spec-Kit Shell Helpers` be split into smaller, more focused modules?**
  _Cohesion score 0.11470985155195682 - nodes in this community are weakly interconnected._