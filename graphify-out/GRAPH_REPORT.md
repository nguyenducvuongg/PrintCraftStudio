# Graph Report - 2-3D_printer_project  (2026-12-09)

## Corpus Check
- 150 files · ~128,365 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 4 file(s) not represented in the graph (top: (none) 2, .resolved 1, .xcstrings 1)

## Summary
- 2475 nodes · 7010 edges · 101 communities (84 shown, 17 thin omitted)
- Extraction: 93% EXTRACTED · 7% INFERRED · 0% AMBIGUOUS · INFERRED: 482 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `3f3191e3`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- PrintCraftCore Module
- PrintCraft Studio Master Roadmap (4 Phases)
- common.sh
- PrintOrder (print_orders table)
- SwiftPM Target: PrintCraftAI
- PrintCraft Studio Constitution (v1.1.0)
- markdown_sections.py
- steps
- LayoutResult
- Generation3DWorkerProtocol
- OrderPhotoItem
- Implementation Plan Template
- CutLineStyle Enum (marginTicks, fullThroughLines, sharedCutLines, cornerTicks)
- StreamingPdfExporter
- PDF Vector Invitation Preservation
- Double
- PrintOrderAggregate
- StoragePaths
- MemoryArbiter
- Sendable
- PrintOrder
- BinRect
- ServiceItem
- OrderIntakeService
- ColorSyncError
- .calculate
- AIModelInstallStatus
- Customer
- CoreImageAdjustmentPipeline
- .swiftlint.yml
- ImageAdjustmentAndDpiTests.swift
- Foundation
- DirectPrintManager
- EdgeInsetsMm
- BorderStyle
- .inMemory
- Task 14: PrintCraftApp Apple HIG SwiftUI/AppKit Views (Light/Dark + VI/EN)
- CoreGraphics
- Implementation Plan: PrintCraft Studio (plan.md)
- ProcessMemoryProbe
- MemoryArbiter Actor
- SeedDataProvider
- PrintCraft2DEngine
- Testing
- PrintOrder
- BinRect
- AIError
- LayoutConfigSidebarView
- String
- SeedVR2BackendConfiguration
- Sha256VerifiedDownloader
- View
- PrintStylePreset
- UpscaleRequest
- StudioAppStore
- .solveID3x4
- LabColorMatcher
- Package.swift
- PhotoWorkspaceView
- StudioAppStore
- PrintCraftCore.swift
- Seam3DProtocols.swift
- Model3DEngineKind
- TestImageFixture
- AIUpscaleCompareView
- NavigationShellView
- MacBookResourceMonitor
- InstalledAIModel
- PrinterCalibrationView
- seamProtocolsSupportSendableStubConformancesAndSandboxSafeProbe
- TurnaroundSheetCalibration
- TemplateGalleryView
- MockModelTransferClient
- CustomerCRMView
- Studio3DStep
- Generation3DWorkerProtocol
- .recomputeLayout
- AppDestination
- UnifiedModelHubView
- CropPanOverlayView
- FastBatchCoreMLUpscaler
- .exportPdf
- DomainModelsValidationTests.swift
- Studio3DPreviewView
- ModelCatalog
- StudioAppStore
- KanbanBoardView
- PricingConfigView
- Seam3DError
- StorageBackupSettingsView
- OnboardingOverlayView
- Studio2DStep
- ColorAdjustmentPanelView
- .validateOrderID
- .clamped
- package_dmg.sh

## God Nodes (most connected - your core abstractions)
1. `PrintCraftCore` - 88 edges
2. `SizeMm` - 86 edges
3. `OrderPhotoItem` - 69 edges
4. `PrintOrder` - 67 edges
5. `InstalledAIModel` - 60 edges
6. `LayoutSheetConfiguration` - 55 edges
7. `StudioAppStore` - 52 edges
8. `RectMm` - 49 edges
9. `ServiceItem` - 47 edges
10. `AIError` - 46 edges

## Surprising Connections (you probably didn't know these)
- `Custom Dimensions & Optimal Manual Hand-Cut Guides (4 Styles + Dual-Tone + Margin Labels)` --references--> `CutLineStyle Enum (marginTicks, fullThroughLines, sharedCutLines, cornerTicks)`  [INFERRED]
  docs/superpowers/specs/2026-12-05-printcraft-studio-design.md → specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md
- `Task 13: PrintCraft3DBridge Seam (Seam3DProtocols & OpenSourceMacOS3DModelCatalog)` --implements--> `Principle VI: Honest Capability Boundaries & Knowledge Graph Currency`  [INFERRED]
  docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md → .specify/memory/constitution.md
- `seasonalFrameOverlayRendersCleanlyIn300DpiPdf()` --calls--> `StreamingPdfExporter`  [INFERRED]
  Tests/PrintCraft2DEngineTests/SeasonalFrameBundleTests.swift → Sources/PrintCraft2DEngine/Printing/StreamingPdfExporter.swift
- `catalogIncludesAll6MacOSOpenSource3DEnginesAndDefaultsColabOff()` --references--> `OpenSourceMacOS3DModelCatalog`  [INFERRED]
  Tests/PrintCraft3DBridgeTests/SeamContractTests.swift → Sources/PrintCraft3DBridge/Catalog/OpenSourceMacOS3DModelCatalog.swift
- `catalogMatchesPinnedIdsAndSha256Formats()` --references--> `OpenSourceMacOS3DModelCatalog`  [INFERRED]
  Tests/PrintCraft3DBridgeTests/SeamContractTests.swift → Sources/PrintCraft3DBridge/Catalog/OpenSourceMacOS3DModelCatalog.swift

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Four-Phase PrintCraft Studio Roadmap Progression** — docs_roadmap_phase1_2d_studio, docs_roadmap_phase2_gemini_and_3d_studio, docs_roadmap_phase3_manifold_print_prep, docs_roadmap_phase4_macbook_polish_notarize [EXTRACTED 1.00]
- **macOS Native Light/Dark White-Paper, VI/EN Bilingual & Laptop Thermal/Power Discipline** — specs_001_unified_studio_2d_mvp_spec_fr_018_theme_and_bilingual_ui, specs_001_unified_studio_2d_mvp_spec_fr_019_laptop_thermal_battery_discipline, specs_001_unified_studio_2d_mvp_data_model_apppreferences, specs_001_unified_studio_2d_mvp_plan_macbook_resource_monitor, specs_001_unified_studio_2d_mvp_plan_localizable_xcstrings, specs_001_unified_studio_2d_mvp_plan_canvas1to1view_white_paper [EXTRACTED 1.00]
- **Manual Cutting Optimization & Dual-Tone Cut-Mark System** — specs_001_unified_studio_2d_mvp_spec_manual_cutting_optimization, specs_001_unified_studio_2d_mvp_contracts_layoutenginecontract_cutlinestyle, specs_001_unified_studio_2d_mvp_contracts_layoutenginecontract_cutlinecontrastmode, specs_001_unified_studio_2d_mvp_contracts_layoutenginecontract_manual_cutting_optimization, specs_001_unified_studio_2d_mvp_contracts_renderandprintcontract_manual_cut_marks_and_margin_labels [EXTRACTED 1.00]
- **Phase 1 Zero-BLOB, MemoryArbiter, ResourceMonitor & 1:1 Streaming Print Pipeline** — docs_superpowers_plans_2026_12_05_phase1_2d_studio_and_shop_core_memory_arbiter, docs_superpowers_plans_2026_12_05_phase1_2d_studio_and_shop_core_macbook_resource_monitor, docs_superpowers_plans_2026_12_05_phase1_2d_studio_and_shop_core_security_scoped_bookmark_service, docs_superpowers_plans_2026_12_05_phase1_2d_studio_and_shop_core_streaming_pdf_exporter, docs_superpowers_plans_2026_12_05_phase1_2d_studio_and_shop_core_direct_print_and_calibration, docs_superpowers_plans_2026_12_05_phase1_2d_studio_and_shop_core_ai_upscalers [EXTRACTED 1.00]
- **Phase 2 Gemini Creative & Full form3d 3D Studio Parity Seam** — specs_001_unified_studio_2d_mvp_contracts_future3dseamcontract_geminicreativestudioprotocol, specs_001_unified_studio_2d_mvp_contracts_future3dseamcontract_printstylepreset, specs_001_unified_studio_2d_mvp_contracts_future3dseamcontract_studio3dstep, specs_001_unified_studio_2d_mvp_contracts_future3dseamcontract_turnaroundsheetcalibration, specs_001_unified_studio_2d_mvp_contracts_future3dseamcontract_viewportshadingmode, specs_001_unified_studio_2d_mvp_contracts_future3dseamcontract_generation3dworkerprotocol [EXTRACTED 1.00]
- **PrintCraft Studio 6-Module SwiftPM Architecture** — docs_superpowers_specs_2026_12_05_printcraft_studio_design_module_printcraft_app, docs_superpowers_specs_2026_12_05_printcraft_studio_design_module_printcraft_2d_engine, specs_001_unified_studio_2d_mvp_contracts_shoprepositorycontract_printcraftshop_module, specs_001_unified_studio_2d_mvp_contracts_aienhancementcontract_printcraftai_module, docs_superpowers_specs_2026_12_05_printcraft_studio_design_module_printcraft_3d_bridge, specs_001_unified_studio_2d_mvp_contracts_aienhancementcontract_printcraftcore [EXTRACTED 1.00]
- **Unified Memory Arbiter & Multi-Tier AI Runtime Ecosystem** — specs_001_unified_studio_2d_mvp_contracts_aienhancementcontract_memoryarbiter, specs_001_unified_studio_2d_mvp_contracts_aienhancementcontract_imageupscalerprotocol, specs_001_unified_studio_2d_mvp_contracts_future3dseamcontract_generation3dworkerprotocol, specs_001_unified_studio_2d_mvp_data_model_installedaimodel [EXTRACTED 1.00]
- **24 GB Unified Memory & Storage Discipline Mechanisms** — specs_001_unified_studio_2d_mvp_research_zero_blob_bookmarks, specs_001_unified_studio_2d_mvp_research_streaming_pdf_colorsync_print, specs_001_unified_studio_2d_mvp_research_two_tier_ai_memory_arbiter [INFERRED 0.85]
- **Spec-Kit Workflow Document Templates** — specify_templates_constitution_template_document, specify_templates_spec_template_document, specify_templates_plan_template_document, specify_templates_tasks_template_document, specify_templates_checklist_template_document [INFERRED 0.85]

## Communities (101 total, 17 thin omitted)

### Community 0 - "PrintCraftCore Module"
Cohesion: 0.12
Nodes (19): FastBatchCoreMLUpscaler, SeedVR2MLXUpscaler & LabColorMatcher, APFSCoWHelper (Darwin.clonefile), AppDatabase (GRDB SQLite WAL + FTS5 Zero-BLOB), GRDBShopRepository (FTS5 CRM < 100ms & Order Cloning), IDValidator (Regex Whitelist & Path Traversal Guard), MacBookResourceMonitor (ProcessInfo.thermalState, MemoryPressure & LowPowerMode Throttling), MemoryArbiter Actor (<= 17.5 GB Budget on 24 GB Unified Memory), ModelCatalog & Sha256VerifiedDownloader (+11 more)

### Community 1 - "PrintCraft Studio Master Roadmap (4 Phases)"
Cohesion: 0.07
Nodes (33): Custom Paper/Frame Dimensions & Optimal Manual Cut Guides (CutLineStyle + Guillotine Corridors), PrintCraft Studio Master Roadmap (4 Phases), 100% form3d Parity & Security Hardening Table, Gemini Creative Studio Auth (Google One AI Pro agy CLI + Keychain API Key + Opt-in Privacy Gate), M1.1: Core SwiftPM Foundation, Zero-BLOB SQLite & MemoryArbiter, M1.2: 6-Mode 2D Layout Engine, Custom Dimensions & Optimal Manual Cut Guides, M1.3: Metal CoreImage, Vector PDF Extraction, ColorSync ICC, Streaming 300 DPI PDF & 1:1 Print, M1.4: Specialized 3x4/Polaroid/Photobooth Templates, 50 Seasonal Frames & 2-Tier SeedVR2 AI (+25 more)

### Community 2 - "common.sh"
Cohesion: 0.11
Nodes (30): check-prerequisites.sh script, check_dir(), check_file(), find_specify_root(), format_speckit_command(), get_current_branch(), get_feature_paths(), get_invoke_separator() (+22 more)

### Community 3 - "PrintOrder (print_orders table)"
Cohesion: 0.08
Nodes (31): CutLineStyle Enum (marginTicks, fullThroughLines, sharedCutLines, cornerTicks), 3x4 ID Photo Presets (49-up & 36-up A4, 10-up 10x15), DirectPrintServiceProtocol, 200 DPI Blurry Warning Threshold, ImageProcessingPipelineProtocol, Deterministic Service Grouping, Tiered & Add-on Pricing, First-Launch Seed Catalog (5 Services, 4 Presets, 50+ Templates), ShopRepositoryProtocol (+23 more)

### Community 4 - "SwiftPM Target: PrintCraftAI"
Cohesion: 0.07
Nodes (19): Contract: PrintCraftAI — MemoryArbiter, AI Upscaling & Model Hub, Tier 1: fastBatch (Core ML ANE), ImageUpscalerProtocol & UpscaleRequest, Tier 2: seedVR2Restore (MLX-Swift Native), Localizable.xcstrings (Vietnamese-Default & English String Catalog), MLX-Swift Native Apple Silicon AI Runtime, SwiftPM Target: PrintCraftAI, Validation: Custom Sizes, Hand-Cut Guides, Light/Dark White Paper & Live VI/EN Switch (+11 more)

### Community 5 - "PrintCraft Studio Constitution (v1.1.0)"
Cohesion: 0.15
Nodes (10): Phase 1 Implementation Plan (2D Photo Print Studio & Shop Ops Core), Builder Implementation Delegation Boundaries, PrintCraft Studio Master Design Document, Apple HIG NavigationSplitView Light/Dark (#FFFFFF Paper) & VI/EN Localization, Custom Dimensions & Optimal Manual Hand-Cut Guides (4 Styles + Dual-Tone + Margin Labels), Phase 1: Shop Ops Core & 2D Photo Print Studio, PrintCraft Studio Unified macOS App, PrintCraft Studio Constitution (v1.1.0) (+2 more)

### Community 6 - "markdown_sections.py"
Cohesion: 0.13
Nodes (8): _anchor(), _link_labels(), _main(), replace_section(), SectionCandidate, SectionDiagnostic, SectionReplacementError, validate_section_selector()

### Community 7 - "steps"
Cohesion: 0.05
Nodes (37): args, inputs, integration, spec, speckit_review_plan_verdict, speckit_review_spec_verdict, default, prompt (+29 more)

### Community 8 - "LayoutResult"
Cohesion: 0.11
Nodes (12): CutLineContrastMode Enum (darkGray, highContrastDualTone), CutMarkSegmentMm & CutMarkSegmentKind, LayoutResult, LayoutSheet (with straightCutLineCount), LayoutSheetConfiguration, LayoutSolverProtocol, PlacedPhotoSlot, PdfExportServiceProtocol (+4 more)

### Community 9 - "Generation3DWorkerProtocol"
Cohesion: 0.11
Nodes (13): Generation3DWorkerProtocol, MeshPrintPrepProtocol, PartSplitRequest, ConnectorKind & JointKind, Model3DEngineKind Enum, Phase 2 3D Pipeline Recommendations (Watertight STL/3MF & TLS Colab Tunnel), Studio3DStep Enum (5-Step form3d Studio Pipeline), TurnaroundSheetCalibration Struct (Gutter-Valley Crosshair & Quick Swap L/R), ViewportShadingMode & OrthoCameraView Enums (120Hz 3D Viewport), SwiftPM Target: PrintCraft3DBridge (Phase 2/3 Seam) (+5 more)

### Community 10 - "OrderPhotoItem"
Cohesion: 0.11
Nodes (18): EmptySlotSuggestion, LayoutError, .errorDescription, invalidConfiguration, invalidPaperDimensions, itemExceedsPrintableArea, LayoutResult, LayoutSheet (+10 more)

### Community 11 - "Implementation Plan Template"
Cohesion: 0.22
Nodes (7): Requirements Checklist Template, Project Constitution Template, Implementation Plan Template, Spec-Kit Feature Documentation Layout, Feature Specification Template, Functional Requirements, Key Entities & Measurable Outcomes, Task List Template

### Community 12 - "CutLineStyle Enum (marginTicks, fullThroughLines, sharedCutLines, cornerTicks)"
Cohesion: 0.15
Nodes (7): Repeat, Single, Collage & Batch Layout Modes, Contract: PrintCraft2DEngine — Layout & Bin Packing Engine, Grid Layout Mode & Bleed Clamping, SwiftPM Target: PrintCraft2DEngine, US2: 6-Mode Auto Layout, Multi-Size Paper Optimization, Manual Cutting & 1,000-Photo Batch, Task Component: CutMarksGenerator & Manual Cut-Line Styles (T019, T021), Phase 4: US2 Implementation (T019-T024 Layout Solvers, CutMarks & 1,000-Photo Batch)

### Community 13 - "StreamingPdfExporter"
Cohesion: 0.05
Nodes (25): CalibrationWarning, anisotropicFeedDrift, PdfExportError, emptyLayout, .errorDescription, invalidPaperDimensions, invalidTargetDpi, missingSourceAsset (+17 more)

### Community 16 - "Double"
Cohesion: 0.07
Nodes (34): CutMarkAxis, horizontal, vertical, CutMarkOutput, CutMarksGenerator, CutMarkSpan, CutMarkSpanGeometry, CutMarkSegmentKind (+26 more)

### Community 17 - "PrintOrderAggregate"
Cohesion: 0.08
Nodes (6): KanbanFilter, PrintOrderAggregate, PrintOrderSummary, .id, PurgeReport, ShopRepositoryProtocol

### Community 18 - "StoragePaths"
Cohesion: 0.06
Nodes (21): StoragePaths, .aiTempDir, .backupsDir, .dataRoot, .dbFileURL, .models3DDir, .modelsDir, .orders2DDir (+13 more)

### Community 19 - "MemoryArbiter"
Cohesion: 0.13
Nodes (14): AIModelLease, AIResourceError, exceedsSafeMemoryBudget, modelBusy, MemoryArbiter, .currentIdleUnloadGenerationForTesting, .currentLoadedHeavyModelId, .hasActiveHeavyLease (+6 more)

### Community 20 - "Sendable"
Cohesion: 0.04
Nodes (76): Code, borderlessPrinterRequired, itemSkipped, marginTooNarrowForCutLabels, DpiCheckResult, PdfExportProgress, Code, anisotropicFeedDrift (+68 more)

### Community 21 - "PrintOrder"
Cohesion: 0.08
Nodes (19): CutLineContrastMode, darkGray, highContrastDualTone, CutLineStyle, cornerTicks, fullThroughLines, marginTicks, sharedCutLines (+11 more)

### Community 22 - "BinRect"
Cohesion: 0.21
Nodes (9): ShelfOrientationPolicy, maxRowFill, minHeight, ShelfStripPacker, ShelfRow, SizeGroup, .frontOrder, .hasRemaining (+1 more)

### Community 23 - "ServiceItem"
Cohesion: 0.09
Nodes (23): SystemPrinterDescriptor, Order3DMetadata, .id, OrderAddonItem, PrinterConfiguration, PrintPreset, PrintTemplate, ServiceItem (+15 more)

### Community 24 - "OrderIntakeService"
Cohesion: 0.05
Nodes (44): IntakeBatchResult, IntakeSkipError, archiveCopyFailed, bookmarkCreationFailed, .errorDescription, fileNotFound, passwordProtectedPDF, thumbnailGenerationFailed (+36 more)

### Community 25 - "ColorSyncError"
Cohesion: 0.12
Nodes (13): ColorSyncError, conversionFailed, .errorDescription, invalidICCProfile, nonCMYKProfile, unreadableProfile, unsupportedProfileExtension, ColorSyncSoftProofing (+5 more)

### Community 26 - ".calculate"
Cohesion: 0.12
Nodes (11): .unpaidTotalPill, OrderPricingBreakdown, OrderPricingLineItem, ReceiptFormatter, TieredPricingCalculator, batchRunIsNonBillable(), multiSizeOrderGroupsItemsByEffectiveServiceIdAndRespectsTierPerGroup(), perSetID3x4RoundsUpSetsOfSix() (+3 more)

### Community 27 - "AIModelInstallStatus"
Cohesion: 0.14
Nodes (10): AIModelInstallStatus, corrupted, downloading, notInstalled, phase2Planned, ready, verifying, downloaderVerifiesSha256DetectsCorruptionAndDeletesCleanly() (+2 more)

### Community 28 - "Customer"
Cohesion: 0.09
Nodes (3): Customer, GRDBShopRepository, CustomerDetailSummary

### Community 29 - "CoreImageAdjustmentPipeline"
Cohesion: 0.06
Nodes (25): CoreImageAdjustmentPipeline, ImagePipelineError, .errorDescription, invalidTargetPixelSize, renderFailed, unreadableSourceImage, ImageProcessingPipelineProtocol, DpiAnalyzer (+17 more)

### Community 31 - ".swiftlint.yml"
Cohesion: 0.07
Nodes (27): excluded, file_length, error, warning, force_cast, force_try, force_unwrapping, function_body_length (+19 more)

### Community 32 - "ImageAdjustmentAndDpiTests.swift"
Cohesion: 0.19
Nodes (6): TestImageFixture, TestImageFixtureError, cgContextCreationFailed, iccProfileUnavailable, imageEncodingFailed, pdfCreationFailed

### Community 33 - "Foundation"
Cohesion: 0.10
Nodes (11): ColorSync, CoreText, Dispatch, Foundation, GRDB, os, PrintCraftCore, PrintCraft2DEngineModule (+3 more)

### Community 34 - "DirectPrintManager"
Cohesion: 0.07
Nodes (28): CalibrationTestSheetError, .errorDescription, paperTooSmallForCalibrationInset, pdfContextCreationFailed, CalibrationTestSheetGenerator, TextAlignment, center, leading (+20 more)

### Community 35 - "EdgeInsetsMm"
Cohesion: 0.08
Nodes (25): EdgeInsetsMm, .horizontalTotal, .verticalTotal, LayoutSolverProtocol, BatchCollector, GridSolver, RepeatSolver, SingleSolver (+17 more)

### Community 36 - "BorderStyle"
Cohesion: 0.13
Nodes (17): SeasonalFrameMetadata, BorderStyle, none, thickBase, thin, SeasonType, christmas, summer (+9 more)

### Community 37 - ".inMemory"
Cohesion: 0.17
Nodes (17): GRDBShopRepository, catalogTemplatesAndPrintersRoundTrip(), fts5CustomerSearchUnder100MsOn2000Customers(), fts5SearchHandlesVietnameseDiacriticsSpecialCharactersAndEmptyQuery(), updateOrderStatusClearsPurgedAtWhenMovingDeliveredOrderBackToKanban(), upsertCustomerPreservesTransactionalCountersWhenEditingProfile(), customersFtsTriggersSyncInsertUpdateDeleteAndDiacritics(), ftsCustomerIds() (+9 more)

### Community 38 - "Task 14: PrintCraftApp Apple HIG SwiftUI/AppKit Views (Light/Dark + VI/EN)"
Cohesion: 0.20
Nodes (15): AppPreferences (AppearanceMode, AppLanguage vi-default, GeminiConnectorMode, CloudPrivacyConsent), BasicLayoutSolvers (Grid, Repeat, Single, Batch), CutMarksGenerator (marginTicks, fullThroughLines, sharedCutLines, cornerTicks, Dual-Tone & Margin Labels), CalibrationTestSheetGenerator & DirectPrintManager (1:1 NSPrintOperation), Task 2: Canonical Domain Models, Enums & Field Validation, GeometryTypes (mm/pt Conversion & Bleed Clamping), Task 10: Intake, DPI, Non-Destructive CoreImage Metal, ColorSync & PDF Extractor, Localizable.xcstrings (Vietnamese Default sourceLanguage & English) (+7 more)

### Community 39 - "CoreGraphics"
Cohesion: 0.16
Nodes (7): CoreGraphics, CoreImage, CoreImage.CIFilterBuiltins, ImageIO, Metal, PDFKit, rasterizeFirstPdfPage()

### Community 40 - "Implementation Plan: PrintCraft Studio (plan.md)"
Cohesion: 0.16
Nodes (16): Specification Quality Checklist (001-unified-studio-2d-mvp), Contract: PrintCraft3DBridge — Phase 2 (Gemini Creative + form3d) & Phase 3 (C++ Manifold) Seam, Contract: PrintCraft2DEngine — Image Processing, PDF Extraction, ColorSync & Printing, Contract: PrintCraftShop — ShopRepository & Storage Lifecycle, Data Model: PrintCraft Studio (001-unified-studio-2d-mvp), Implementation Plan: PrintCraft Studio (plan.md), Quickstart & Validation Guide (quickstart.md), Phase 0 Research & Architectural Decisions (research.md) (+8 more)

### Community 41 - "ProcessMemoryProbe"
Cohesion: 0.18
Nodes (6): Darwin, ProcessMemoryProbe, APFSCoWHelper, StreamingPdfBenchmarkTests, processMemoryProbeReportsPositiveResidentBytesAndPeakDelta(), apfsCoWHelperClonesFileAndDirectoryPreservingIsolation()

### Community 42 - "MemoryArbiter Actor"
Cohesion: 0.12
Nodes (14): AIModelHubProtocol, MemoryArbiter Actor, InstalledAIModel (installed_ai_models table), MacBookResourceMonitor (Thermal, Memory Pressure & Battery Throttling), SwiftPM Target: PrintCraftCore, Target Environment: MacBook Pro M4 Pro 24 GB / macOS 15+, Validation Scenario V1: Automated Core Suite (swift test --parallel), Entity: InstalledAIModel (+6 more)

### Community 43 - "SeedDataProvider"
Cohesion: 0.27
Nodes (3): SeedDataProvider, AIModelDescriptor, PresetDescriptor

### Community 44 - "PrintCraft2DEngine"
Cohesion: 0.15
Nodes (7): AppKit, Observation, PrintCraft2DEngine, PrintCraftAI, PrintCraftShop, SwiftUI, UniformTypeIdentifiers

### Community 45 - "Testing"
Cohesion: 0.12
Nodes (4): CryptoKit, PrintCraft3DBridge, Synchronization, Testing

### Community 46 - "PrintOrder"
Cohesion: 0.08
Nodes (15): PrintOrder, OrderStatus, delivered, inProgress, new, printed, GRDBShopRepository, ShopRepositoryError (+7 more)

### Community 47 - "BinRect"
Cohesion: 0.11
Nodes (19): BinRect, .area, .maxX, .maxY, .minX, .minY, FreeRectBin, PlacementCandidate (+11 more)

### Community 48 - "AIError"
Cohesion: 0.09
Nodes (17): AIError, checksumMismatch, downloadFailed, .errorDescription, exceedsSafeMemoryBudget, fileSystemError, insufficientDiskSpace, invalidUpscaleRequest (+9 more)

### Community 49 - "LayoutConfigSidebarView"
Cohesion: 0.06
Nodes (29): LayoutConfigSidebarView, .batchControls, .bleedBinding, .body, .borderStyleBinding, .cornerRadiusBinding, .customHeightBinding, .customWidthBinding (+21 more)

### Community 50 - "String"
Cohesion: 0.13
Nodes (12): SeasonalFrameBundle, AppL10n, .body, .paperAndModeSection, .presetsPane, AppLanguage, english, vietnamese (+4 more)

### Community 51 - "SeedVR2BackendConfiguration"
Cohesion: 0.09
Nodes (8): MLX, DefaultTiledSeedVR2Backend, TilePlan, MLXSeedVR2WeightProvider, SeedVR2BackendConfiguration, SeedVR2InferenceBackend, AsyncInferenceGate, BlockingSeedVR2Backend

### Community 52 - "Sha256VerifiedDownloader"
Cohesion: 0.16
Nodes (5): ModelTransferClient, Sha256VerifiedDownloader, URLSessionModelTransferClient, downloaderRejectsChecksumMismatchAndUnpinnedUrls(), downloaderRejectsPathTraversalModelIdentifiers()

### Community 53 - "View"
Cohesion: 0.13
Nodes (9): Canvas1to1View, .activeCutSegments, .activeSheet, .body, .canvasToolbar, .sheetPaginator, SlotCanvasTile, .badgeOverlay (+1 more)

### Community 54 - "PrintStylePreset"
Cohesion: 0.13
Nodes (15): CloudPrivacyConsentToken, CreativeImageRequest, CreativeImageResult, PrintStylePreset, animeWatercolor2D, chibiVinylToy, clayFigurine, .defaultAspectRatio (+7 more)

### Community 55 - "UpscaleRequest"
Cohesion: 0.18
Nodes (14): ImageUpscalerProtocol, UpscaleRequest, UpscaleResult, UpscaleTier, fastBatch, seedVR2Restore, SeedVR2MLXUpscaler, BackendEventTracker (+6 more)

### Community 57 - ".solveID3x4"
Cohesion: 0.19
Nodes (9): SpecializedPresetHelper, GridPresetSpec, PhotoboothGeometry, SpecializedTemplateSolver, assertStripConsecutive4Frames(), id3x4AndPolaroidMiniMatchExactCardCounts(), id3x4Max49SharedCutLinesAndSafe36Margins(), photobooth4StripArrangesConsecutiveVerticalFrames() (+1 more)

### Community 58 - "LabColorMatcher"
Cohesion: 0.20
Nodes (5): LabColor, LabColorMatcher, LabStatistics, RGBABuffer, labColorMatcherRestoresShiftedSkinAndClothTonesUnderTwoDeltaUnits()

### Community 60 - "PhotoWorkspaceView"
Cohesion: 0.13
Nodes (10): PhotoWorkspaceView, .body, .cropItemBinding, .currentSheet, .emptyDropOverlay, .step2IntakeStrip, .telemetryFooter, .upscaleItemBinding (+2 more)

### Community 61 - "StudioAppStore"
Cohesion: 0.12
Nodes (5): PendingDirectPrintJob, StudioAppStore, .lang, .preferences, .preferredColorScheme

### Community 63 - "Seam3DProtocols.swift"
Cohesion: 0.24
Nodes (8): CutRegion, infinitePlane, scopedBoundingBox, JointPrepRequest, MeshPrintPrepProtocol, PartSplitRequest, PartSplitResult, StubMeshPrintPrep

### Community 64 - "Model3DEngineKind"
Cohesion: 0.13
Nodes (14): MacOS3DModelSpec, .id, .modelId, OpenSourceMacOS3DModelCatalog, Model3DEngineKind, hunyuan3d2MiniTurbo, hunyuan3d2MvTurbo, .localMacOSEngines (+6 more)

### Community 65 - "TestImageFixture"
Cohesion: 0.23
Nodes (5): AITestFixtureError, contextCreationFailed, imageEncodingFailed, imageLoadFailed, TestImageFixture

### Community 66 - "AIUpscaleCompareView"
Cohesion: 0.12
Nodes (7): AIUpscaleCompareView, .body, .comparisonCanvas, .controlsRow, .footerRow, .headerRow, .tierModels

### Community 67 - "NavigationShellView"
Cohesion: 0.14
Nodes (8): NavigationShellView, .bannerStrip, .body, .resourceStatusBadge, .sidebarContent, .toolbarContent, PrintCraftStudioApp, .body

### Community 68 - "MacBookResourceMonitor"
Cohesion: 0.23
Nodes (4): MacBookResourceMonitor, MemoryPressureObserver, .isUnderWarningOrCritical, resourceMonitorThrottlesUnderThermalPowerOrMemoryPressure()

### Community 69 - "InstalledAIModel"
Cohesion: 0.20
Nodes (3): AIModelHubProtocol, InstalledAIModel, .id

### Community 70 - "PrinterCalibrationView"
Cohesion: 0.20
Nodes (6): PrinterCalibrationView, .body, .calibrationCard, .identityAndColorCard, .leftPrinterList, .rightCalibrationForm

### Community 71 - "seamProtocolsSupportSendableStubConformancesAndSandboxSafeProbe"
Cohesion: 0.24
Nodes (5): Environment3DProbe, GeminiCreativeStudioProtocol, catalogIncludesAll6MacOSOpenSource3DEnginesAndDefaultsColabOff(), seamProtocolsSupportSendableStubConformancesAndSandboxSafeProbe(), StubGeminiCreativeStudio

### Community 72 - "TurnaroundSheetCalibration"
Cohesion: 0.20
Nodes (10): Generation3DRequest, OrthoCameraView, back, front, left, right, TurnaroundSheetCalibration, .isValidSlotOrder (+2 more)

### Community 73 - "TemplateGalleryView"
Cohesion: 0.19
Nodes (7): .inspectorContent, TemplateGalleryView, .body, .filteredFrames, .seasonalSection, .seasonFilterBar, .specializedSection

### Community 74 - "MockModelTransferClient"
Cohesion: 0.25
Nodes (4): MockModelTransferClient, TransferCallRecorder, downloaderEnforcesTwoXDiskSpaceGuardBeforeTransfer(), sha256Hex()

### Community 75 - "CustomerCRMView"
Cohesion: 0.23
Nodes (6): .detailContent, CustomerCRMView, .body, .formFields, .leftListPane, .rightDetailPane

### Community 76 - "Studio3DStep"
Cohesion: 0.18
Nodes (11): Generation3DProgressEvent, JointKind, ballAndSocket, snapHinge, Studio3DStep, step1PromptOptimize, step2Turnaround2x2, step3SliceAndRemoveBg (+3 more)

### Community 79 - "AppDestination"
Cohesion: 0.17
Nodes (12): AppDestination, backup, crm, .id, kanban, .localizationKey, modelHub, pricing (+4 more)

### Community 80 - "UnifiedModelHubView"
Cohesion: 0.27
Nodes (3): UnifiedModelHubView, .body, .headerBanner

### Community 81 - "CropPanOverlayView"
Cohesion: 0.26
Nodes (6): CropPanOverlayView, .body, .controlsColumn, .draftKey, .headerBar, .previewStage

### Community 82 - "FastBatchCoreMLUpscaler"
Cohesion: 0.29
Nodes (4): CoreML, DefaultCoreMLFastBatchBackend, FastBatchCoreMLUpscaler, FastBatchInferenceBackend

### Community 84 - "DomainModelsValidationTests.swift"
Cohesion: 0.22
Nodes (6): .paperSurfaceColor, appPreferencesDefaultToVietnameseAndPrivacyProtectedLocalFirst(), printerCalibrationClampsOffsetsToMinus25Through25MmAndValidatesDpi(), printerCalibrationRigidTranslationPreservesCenterAnd1to1Scale(), printOrderComputesUnpaidAmountAndEnforcesBatchInvariants(), vietnameseDefaultAndWhitePaperSurfaceAcrossThemes()

### Community 85 - "Studio3DPreviewView"
Cohesion: 0.24
Nodes (6): Studio3DPreviewView, .body, .environmentProbeCard, .geminiPrivacyGateCard, .honestBoundaryBanner, .openSource3DEnginesCard

### Community 88 - "KanbanBoardView"
Cohesion: 0.33
Nodes (4): KanbanBoardView, .body, .headerBar, .receiptSheet

### Community 89 - "PricingConfigView"
Cohesion: 0.25
Nodes (4): PricingConfigView, .body, .newServiceForm, .servicesPane

### Community 90 - "Seam3DError"
Cohesion: 0.25
Nodes (8): Seam3DError, emptySourceImages, invalidCalibration, invalidProjectID, invalidStepRange, invalidTargetHeight, phase2NotImplemented, phase3NotImplemented

### Community 91 - "StorageBackupSettingsView"
Cohesion: 0.29
Nodes (5): StorageBackupSettingsView, .backupCard, .body, .externalRootCard, .purgeCard

### Community 92 - "OnboardingOverlayView"
Cohesion: 0.33
Nodes (5): OnboardingOverlayView, .body, .footerControls, .slideCard, .slides

### Community 93 - "Studio2DStep"
Cohesion: 0.29
Nodes (7): Studio2DStep, configure, .id, intake, .localizationKey, newOrder, output

### Community 94 - "ColorAdjustmentPanelView"
Cohesion: 0.33
Nodes (3): ColorAdjustmentPanelView, .body, .presetButtons

## Knowledge Gaps
- **414 isolated node(s):** `PackageDescription`, `ColorSync`, `unsupportedProfileExtension`, `unreadableProfile`, `invalidICCProfile` (+409 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 703 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **17 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `OrderPhotoItem`, `StreamingPdfExporter`, `Double`, `PrintOrderAggregate`, `StoragePaths`, `MemoryArbiter`, `Sendable`, `PrintOrder`, `ServiceItem`, `OrderIntakeService`, `ColorSyncError`, `.calculate`, `AIModelInstallStatus`, `Customer`, `CoreImageAdjustmentPipeline`, `ImageAdjustmentAndDpiTests.swift`, `DirectPrintManager`, `EdgeInsetsMm`, `BorderStyle`, `.inMemory`, `SeedDataProvider`, `PrintOrder`, `AIError`, `LayoutConfigSidebarView`, `Sha256VerifiedDownloader`, `View`, `PrintStylePreset`, `UpscaleRequest`, `StudioAppStore`, `.solveID3x4`, `PhotoWorkspaceView`, `StudioAppStore`, `Seam3DProtocols.swift`, `Model3DEngineKind`, `AIUpscaleCompareView`, `NavigationShellView`, `InstalledAIModel`, `PrinterCalibrationView`, `seamProtocolsSupportSendableStubConformancesAndSandboxSafeProbe`, `TurnaroundSheetCalibration`, `TemplateGalleryView`, `MockModelTransferClient`, `CustomerCRMView`, `Studio3DStep`, `.recomputeLayout`, `AppDestination`, `UnifiedModelHubView`, `FastBatchCoreMLUpscaler`, `.exportPdf`, `DomainModelsValidationTests.swift`, `Studio3DPreviewView`, `ModelCatalog`, `StudioAppStore`, `KanbanBoardView`, `PricingConfigView`, `OnboardingOverlayView`, `Studio2DStep`, `ColorAdjustmentPanelView`, `.validateOrderID`?**
  _High betweenness centrality (0.230) - this node is a cross-community bridge._
- **What connects `PackageDescription`, `ColorSync`, `unsupportedProfileExtension` to the rest of the system?**
  _414 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `PrintCraftCore Module` be split into smaller, more focused modules?**
  _Cohesion score 0.12433862433862433 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `OrderPhotoItem`, `StreamingPdfExporter`, `MemoryArbiter`, `Sendable`, `PrintOrder`, `BinRect`, `ServiceItem`, `OrderIntakeService`, `.calculate`, `CoreImageAdjustmentPipeline`, `ImageAdjustmentAndDpiTests.swift`, `DirectPrintManager`, `EdgeInsetsMm`, `BorderStyle`, `SeedDataProvider`, `PrintOrder`, `BinRect`, `AIError`, `LayoutConfigSidebarView`, `String`, `Sha256VerifiedDownloader`, `View`, `PrintStylePreset`, `UpscaleRequest`, `.solveID3x4`, `LabColorMatcher`, `StudioAppStore`, `Seam3DProtocols.swift`, `Model3DEngineKind`, `AIUpscaleCompareView`, `InstalledAIModel`, `PrinterCalibrationView`, `TurnaroundSheetCalibration`, `Studio3DStep`, `.recomputeLayout`, `CropPanOverlayView`, `ColorAdjustmentPanelView`, `.clamped`?**
  _High betweenness centrality (0.101) - this node is a cross-community bridge._
- **Should `PrintCraft Studio Master Roadmap (4 Phases)` be split into smaller, more focused modules?**
  _Cohesion score 0.07207207207207207 - nodes in this community are weakly interconnected._
- **Why does `LayoutConfigSidebarView` connect `LayoutConfigSidebarView` to `BorderStyle`, `TemplateGalleryView`, `PrintCraft2DEngine`, `Double`, `String`, `PrintOrder`, `View`, `ServiceItem`?**
  _High betweenness centrality (0.038) - this node is a cross-community bridge._
- **Should `common.sh` be split into smaller, more focused modules?**
  _Cohesion score 0.11470985155195682 - nodes in this community are weakly interconnected._