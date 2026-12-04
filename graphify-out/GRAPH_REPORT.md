# Graph Report - 2-3D_printer_project  (2026-12-05)

## Corpus Check
- Corpus is ~40,309 words - fits in a single context window. You may not need a graph.

## Summary
- 315 nodes · 496 edges · 17 communities (16 shown, 1 thin omitted)
- Extraction: 88% EXTRACTED · 12% INFERRED · 0% AMBIGUOUS · INFERRED: 58 edges (avg confidence: 0.88)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- Phase 1 TDD Task Plan
- 2D Layout & Bin Packing
- Spec-Kit Shell Helpers
- Spec-Kit Markdown Parser
- Master Design & Constitution
- Spec-Kit Workflow Config
- AI Upscaling & Model Hub
- 3D Seam & Quality Gates
- Workflow Review Parameters
- SwiftPM Architecture & Tech
- 2D Print Flows & Color
- Feature Branch Generator
- Implementation Plan & Research
- SQLite Shop Domain Entities
- SeedVR2 & Memory Arbiter
- M4 Pro Validation & Packaging
- Multi-Size & Grid Solvers

## God Nodes (most connected - your core abstractions)
1. `Feature Specification: PrintCraft Studio Phase 1 (spec.md)` - 17 edges
2. `OrderPhotoItem` - 13 edges
3. `create-new-feature.sh script` - 11 edges
4. `PrintCraft Studio Constitution` - 11 edges
5. `PrintCraft2DEngine Module` - 11 edges
6. `PrintOrder` - 11 edges
7. `steps` - 10 edges
8. `PrintCraftApp SwiftUI/AppKit Interface Views (Task 14)` - 10 edges
9. `ShopRepositoryProtocol` - 10 edges
10. `PrintCraft2DEngine Module` - 9 edges

## Surprising Connections (you probably didn't know these)
- `PrintCraft Studio (com.printcraft.studio)` --implements--> `Principle I: Local-First Privacy & macOS Native Excellence`  [INFERRED]
  docs/superpowers/specs/2026-12-05-printcraft-studio-design.md → .specify/memory/constitution.md
- `PrintCraft Studio (com.printcraft.studio)` --implements--> `Principle II: Strict Modularity & Phased Delivery`  [INFERRED]
  docs/superpowers/specs/2026-12-05-printcraft-studio-design.md → .specify/memory/constitution.md
- `CalibrationTestSheetGenerator & DirectPrintManager (Task 11)` --implements--> `Principle V: Test-Driven Quality & Physical Print Fidelity`  [INFERRED]
  docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md → .specify/memory/constitution.md
- `Phase 2 3D Pipeline Recommendations` --conceptually_related_to--> `Order3DMetadata`  [AMBIGUOUS]
  specs/001-unified-studio-2d-mvp/contracts/Future3DSeamContract.md → specs/001-unified-studio-2d-mvp/data-model.md
- `AppDatabase (GRDB SQLite WAL + FTS5) (Task 5)` --implements--> `Principle III: Zero-BLOB Storage & MacBook Memory Discipline`  [INFERRED]
  docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md → .specify/memory/constitution.md

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **PrintCraft Studio 6-Module SwiftPM Architecture** — docs_superpowers_specs_2026_12_05_printcraft_studio_design_module_printcraft_app, docs_superpowers_specs_2026_12_05_printcraft_studio_design_module_printcraft_2d_engine, docs_superpowers_specs_2026_12_05_printcraft_studio_design_module_printcraft_shop, docs_superpowers_specs_2026_12_05_printcraft_studio_design_module_printcraft_ai, docs_superpowers_specs_2026_12_05_printcraft_studio_design_module_printcraft_3d_bridge, docs_superpowers_specs_2026_12_05_printcraft_studio_design_module_printcraft_core [EXTRACTED 1.00]
- **Spec-Kit Workflow Document Templates** — specify_templates_constitution_template_document, specify_templates_spec_template_document, specify_templates_plan_template_document, specify_templates_tasks_template_document, specify_templates_checklist_template_document [INFERRED 0.85]
- **Phase 1 Zero-BLOB, MemoryArbiter & 1:1 Streaming Print Pipeline** — docs_superpowers_plans_2026_12_05_phase1_2d_studio_and_shop_core_memory_arbiter, docs_superpowers_plans_2026_12_05_phase1_2d_studio_and_shop_core_security_scoped_bookmark_service, docs_superpowers_plans_2026_12_05_phase1_2d_studio_and_shop_core_streaming_pdf_exporter, docs_superpowers_plans_2026_12_05_phase1_2d_studio_and_shop_core_direct_print_and_calibration, docs_superpowers_plans_2026_12_05_phase1_2d_studio_and_shop_core_ai_upscalers [EXTRACTED 1.00]
- **PrintOrder Persistence & Pricing Aggregate** — specs_001_unified_studio_2d_mvp_data_model_customer, specs_001_unified_studio_2d_mvp_data_model_printorder, specs_001_unified_studio_2d_mvp_data_model_orderphotoitem, specs_001_unified_studio_2d_mvp_data_model_orderaddonitem, specs_001_unified_studio_2d_mvp_data_model_serviceitem [EXTRACTED 1.00]
- **2D Layout, ColorSync & Direct Print Pipeline** — specs_001_unified_studio_2d_mvp_contracts_layoutenginecontract_layoutsolverprotocol, specs_001_unified_studio_2d_mvp_contracts_renderandprintcontract_imageprocessingpipelineprotocol, specs_001_unified_studio_2d_mvp_contracts_renderandprintcontract_pdfexportserviceprotocol, specs_001_unified_studio_2d_mvp_contracts_renderandprintcontract_directprintserviceprotocol [EXTRACTED 1.00]
- **Unified Memory Arbiter & Multi-Tier AI Runtime Ecosystem** — specs_001_unified_studio_2d_mvp_contracts_aienhancementcontract_memoryarbiter, specs_001_unified_studio_2d_mvp_contracts_aienhancementcontract_imageupscalerprotocol, specs_001_unified_studio_2d_mvp_contracts_future3dseamcontract_generation3dworkerprotocol, specs_001_unified_studio_2d_mvp_data_model_installedaimodel [EXTRACTED 1.00]
- **Six SwiftPM Targets Forming PrintCraft Studio Architecture** — specs_001_unified_studio_2d_mvp_plan_module_printcraft_core, specs_001_unified_studio_2d_mvp_plan_module_printcraft_shop, specs_001_unified_studio_2d_mvp_plan_module_printcraft_2d_engine, specs_001_unified_studio_2d_mvp_plan_module_printcraft_ai, specs_001_unified_studio_2d_mvp_plan_module_printcraft_3d_bridge, specs_001_unified_studio_2d_mvp_plan_module_printcraft_app [EXTRACTED 1.00]
- **Phase 1 MVP Core Execution Pipeline (Foundational + US1 + US2 + US3)** — specs_001_unified_studio_2d_mvp_tasks_phase2_foundational, specs_001_unified_studio_2d_mvp_tasks_phase3_us1, specs_001_unified_studio_2d_mvp_tasks_phase4_us2, specs_001_unified_studio_2d_mvp_tasks_phase5_us3 [EXTRACTED 1.00]
- **24 GB Unified Memory & Storage Discipline Mechanisms** — specs_001_unified_studio_2d_mvp_research_zero_blob_bookmarks, specs_001_unified_studio_2d_mvp_research_streaming_pdf_colorsync_print, specs_001_unified_studio_2d_mvp_research_two_tier_ai_memory_arbiter [INFERRED 0.85]

## Communities (17 total, 1 thin omitted)

### Community 0 - "Phase 1 TDD Task Plan"
Cohesion: 0.07
Nodes (35): FastBatchCoreMLUpscaler, SeedVR2MLXUpscaler & LabColorMatcher (Task 12), APFSCoWHelper (Darwin.clonefile) (Task 3), AppDatabase (GRDB SQLite WAL + FTS5) (Task 5), BasicLayoutSolvers (GridSolver, RepeatSolver, SingleSolver, BatchCollector) (Task 8), CalibrationTestSheetGenerator & DirectPrintManager (Task 11), Phase 1 Implementation Plan (2D Studio & Shop Ops Core), PrintCraftCore Domain Models & Calibration/DPI Math (Task 2), GeometryTypes (UnitConverter) & CutMarksGenerator (Task 8) (+27 more)

### Community 1 - "2D Layout & Bin Packing"
Cohesion: 0.07
Nodes (32): Repeat, Single, Collage & Batch Layout Modes, Contract: PrintCraft2DEngine — Layout & Bin Packing Engine, Grid Layout Mode & Bleed Clamping, 3x4 ID Photo Presets (49-up & 36-up A4, 10-up 10x15), LayoutResult, LayoutSheetConfiguration, LayoutSolverProtocol, PlacedPhotoSlot (+24 more)

### Community 2 - "Spec-Kit Shell Helpers"
Cohesion: 0.16
Nodes (21): check-prerequisites.sh script, check_dir(), check_file(), find_specify_root(), format_speckit_command(), get_current_branch(), get_feature_paths(), get_invoke_separator() (+13 more)

### Community 3 - "Spec-Kit Markdown Parser"
Cohesion: 0.13
Nodes (8): _anchor(), _link_labels(), _main(), replace_section(), SectionCandidate, SectionDiagnostic, SectionReplacementError, validate_section_selector()

### Community 4 - "Master Design & Constitution"
Cohesion: 0.12
Nodes (12): Implementation Delegation Boundaries (Section 6), PrintCraft Studio Master Design Document, PrintCraft Studio (com.printcraft.studio), PrintCraft Studio Constitution, macOS Application Support & Caches Storage Layout, Requirements Checklist Template, Project Constitution Template, Implementation Plan Template (+4 more)

### Community 5 - "Spec-Kit Workflow Config"
Cohesion: 0.09
Nodes (22): args, any, requires, integrations, speckit_version, schema_version, steps, command (+14 more)

### Community 6 - "AI Upscaling & Model Hub"
Cohesion: 0.10
Nodes (15): AIModelHubProtocol, Contract: PrintCraftAI — MemoryArbiter, AI Upscaling & Model Hub, Tier 1: fastBatch (Core ML ANE), ImageUpscalerProtocol & UpscaleRequest, MemoryArbiter Actor, PrintCraftAI Module, PrintCraftCore Module, Tier 2: seedVR2Restore (MLX-Swift Native) (+7 more)

### Community 7 - "3D Seam & Quality Gates"
Cohesion: 0.17
Nodes (13): Specification Quality Checklist (checklists/requirements.md), SwiftPM Target: PrintCraft3DBridge (Phase 2/3 Seam), C++20 Manifold Geometry Library (Phase 3), Legacy Architecture Reference: form3d, Business Spec Reference: dac-ta-ung-dung-in-anh.md, Feature Specification: PrintCraft Studio Phase 1 (spec.md), Unified Model Hub (Open AI Model Center), Phase 2 Scope: 3D Model Generation (Text & 2x2 Turnaround) (+5 more)

### Community 8 - "Workflow Review Parameters"
Cohesion: 0.13
Nodes (15): inputs, integration, spec, speckit_review_plan_verdict, speckit_review_spec_verdict, default, prompt, type (+7 more)

### Community 9 - "SwiftPM Architecture & Tech"
Cohesion: 0.23
Nodes (11): GRDB.swift SQLite WAL + FTS5 Zero-BLOB Storage, MLX-Swift Native Apple Silicon AI Runtime, SwiftPM Target: PrintCraft2DEngine, SwiftPM Target: PrintCraftAI, SwiftPM Target: PrintCraftApp, SwiftPM Target: PrintCraftCore, SwiftPM Target: PrintCraftShop, Validation Scenario V1: Automated Core Suite (swift test --parallel) (+3 more)

### Community 10 - "2D Print Flows & Color"
Cohesion: 0.20
Nodes (11): Validation Scenario V2: Counter Print-Shop E2E UI Flow, 2D Photo Print Studio, US1: 4-Step Layout Flow, Multi-Source Intake & 1:1 Interactive Preview, US3: 300 DPI PDF Export, 1:1 Direct Print, 4-Edge Margin Calibration & ICC Color, US4: Specialized Templates (3x4 ID, Polaroid, Photobooth & 50 Seasonal Frames), US5: Non-Destructive Editing, Vector PDF Extraction, Blurry Warning & Local AI Upscaling, Phase 3: US1 Implementation (T013-T018 Intake & 1:1 Canvas), Phase 5: US3 Implementation (T025-T030 PDF 300 DPI, Direct Print & ICC) (+3 more)

### Community 11 - "Feature Branch Generator"
Cohesion: 0.36
Nodes (9): clean_branch_name(), contains_non_ascii(), fit_branch_name(), generate_branch_name(), get_highest_from_specs(), is_feature_number_in_range(), create-new-feature.sh script, spec_prefix_exists() (+1 more)

### Community 12 - "Implementation Plan & Research"
Cohesion: 0.20
Nodes (6): Module Interface Contracts (Shop, Layout, RenderAndPrint, AIEnhancement, Future3DSeam), Data Model Reference (data-model.md), Implementation Plan: PrintCraft Studio (plan.md), Phase 0 Research & Architectural Decisions (research.md), Implementation Tasks: PrintCraft Studio Phase 1 (tasks.md), Phase 1: Setup (T001-T003 SwiftPM Manifest & Linting)

### Community 13 - "SQLite Shop Domain Entities"
Cohesion: 0.25
Nodes (8): Entity: Customer (CRM), Entity: InstalledAIModel, Entity: OrderPhotoItem, Entity: PrintOrder (Unified Order), Entity: PrintPreset, Entity: PrintTemplate, Entity: PrinterConfiguration, Entity: ServiceItem (Pricing Catalog)

### Community 14 - "SeedVR2 & Memory Arbiter"
Cohesion: 0.40
Nodes (3): SeedVR2 Model Tiers (3B MLX INT8, 3B MLX FP16, 7B Q4 with VAE Tiling), SeedVR2 High-Detail Local AI Upscaling, Task Component: SeedVR2MLXUpscaler (T039)

### Community 15 - "M4 Pro Validation & Packaging"
Cohesion: 0.50
Nodes (4): Quickstart & Validation Guide (quickstart.md), Target Environment: MacBook Pro M4 Pro 24 GB / macOS 15+, Task T053: Graphify Knowledge Graph Update, Phase 9: Polish, E2E Validation & Packaging (T050-T053)

## Ambiguous Edges - Review These
- `Order3DMetadata` → `Phase 2 3D Pipeline Recommendations`  [AMBIGUOUS]
  specs/001-unified-studio-2d-mvp/contracts/Future3DSeamContract.md · relation: conceptually_related_to

## Knowledge Gaps
- **31 isolated node(s):** `macOS Application Support & Caches Storage Layout`, `Spec-Kit Feature Documentation Layout`, `Functional Requirements, Key Entities & Measurable Outcomes`, `Implementation Delegation Boundaries (Section 6)`, `APFSCoWHelper (Darwin.clonefile) (Task 3)` (+26 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 105 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **1 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `PrintCraft Studio Constitution` connect `Master Design & Constitution` to `Phase 1 TDD Task Plan`?**
  _High betweenness centrality (0.023) - this node is a cross-community bridge._
- **Are the 3 inferred relationships involving `OrderPhotoItem` (e.g. with `ImageUpscalerProtocol & UpscaleRequest` and `Empty-Slot Gift Suggestion Rule`) actually correct?**
  _`OrderPhotoItem` has 3 INFERRED edges - model-reasoned connections that need verification._
- **What connects `macOS Application Support & Caches Storage Layout`, `Spec-Kit Feature Documentation Layout`, `Functional Requirements, Key Entities & Measurable Outcomes` to the rest of the system?**
  _31 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Phase 1 TDD Task Plan` be split into smaller, more focused modules?**
  _Cohesion score 0.07215541165587419 - nodes in this community are weakly interconnected._
- **Why does `Feature Specification: PrintCraft Studio Phase 1 (spec.md)` connect `3D Seam & Quality Gates` to `Multi-Size & Grid Solvers`, `2D Print Flows & Color`, `Implementation Plan & Research`, `M4 Pro Validation & Packaging`?**
  _High betweenness centrality (0.022) - this node is a cross-community bridge._
- **Should `2D Layout & Bin Packing` be split into smaller, more focused modules?**
  _Cohesion score 0.07215541165587419 - nodes in this community are weakly interconnected._

### Low-confidence Hints
_AMBIGUOUS edges — the extractor was unsure. Verify before acting on these._

- **What is the exact relationship between `Order3DMetadata` and `Phase 2 3D Pipeline Recommendations`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._