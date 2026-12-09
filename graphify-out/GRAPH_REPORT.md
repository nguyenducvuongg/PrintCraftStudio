# Graph Report - 2-3D_printer_project  (2026-12-09)

## Corpus Check
- 151 files · ~130,455 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 4 file(s) not represented in the graph (top: (none) 2, .resolved 1, .xcstrings 1)

## Summary
- 2535 nodes · 7126 edges · 129 communities (96 shown, 33 thin omitted)
- Extraction: 93% EXTRACTED · 7% INFERRED · 0% AMBIGUOUS · INFERRED: 487 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `381893df`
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
- .solveID3x4
- Implementation Plan Template
- CutLineStyle Enum (marginTicks, fullThroughLines, sharedCutLines, cornerTicks)
- .mmToPt
- PDF Vector Invitation Preservation
- Double
- PrintOrderAggregate
- StoragePaths
- MemoryArbiter
- Sendable
- PaperSize
- BinRect
- Customer
- Error
- ColorSyncError
- OrderPricingLineItem
- AIModelCategory
- OrderPhotoItem
- CoreImageAdjustmentPipeline
- .swiftlint.yml
- ImageAdjustmentAndDpiTests.swift
- Foundation
- DirectPrintManager
- LayoutSheetConfiguration
- RectMm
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
- .packSorted
- AIError
- LayoutConfigSidebarView
- SeasonalFrameMetadata
- SeedVR2BackendConfiguration
- Sha256VerifiedDownloader
- View
- PrintStylePreset
- UpscaleRequest
- StudioAppStore
- StreamingPdfExporter
- LabColorMatcher
- Package.swift
- PhotoWorkspaceView
- StudioAppStore
- PrintCraftCore.swift
- Seam3DProtocols.swift
- Model3DEngineKind
- OrderIntakeService
- AIUpscaleCompareView
- NavigationShellView
- MacBookResourceMonitor
- String
- PrinterCalibrationView
- AIModelInstallStatus
- Studio3DStep
- AppPreferences
- MockModelTransferClient
- CustomerCRMView
- .drawMarginCutLabelIfFits
- seamProtocolsSupportSendableStubConformancesAndSandboxSafeProbe
- AppDestination
- UnifiedModelHubView
- CropPanOverlayView
- BinRect
- .calculate
- AIError
- Studio3DPreviewView
- SelectedItemAndAddonSection
- Studio3DStep
- PdfExportWarning
- StorageBackupSettingsView
- Seam3DError
- SizeMm
- OnboardingOverlayView
- SlotCanvasTile
- ColorAdjustmentPanelView
- UpscalerAndPdfExtractTests.swift
- .clamped
- package_dmg.sh
- FastBatchCoreMLUpscaler
- AIModelLease
- PdfExportError
- ModelCatalog
- IntakeSkipError
- AppLanguage
- PurgeReport
- KanbanBoardView
- Customer
- PricingConfigView
- DomainModelsValidationTests.swift
- CloudPrivacyConsentToken
- Worker3DEnvironmentStatus
- Studio2DStep
- PdfAccuracyAndCalibrationTests.swift
- SeedVR2MLXUpscaler.swift
- DatabaseCodingKey
- MediaKind
- StoragePaths

## God Nodes (most connected - your core abstractions)
1. `PrintCraftCore` - 89 edges
2. `SizeMm` - 86 edges
3. `PrintOrder` - 72 edges
4. `OrderPhotoItem` - 64 edges
5. `InstalledAIModel` - 64 edges
6. `StudioAppStore` - 57 edges
7. `LayoutSheetConfiguration` - 55 edges
8. `RectMm` - 49 edges
9. `PaperSize` - 46 edges
10. `LayoutConfigSidebarView` - 46 edges

## Surprising Connections (you probably didn't know these)
- `Task 13: PrintCraft3DBridge Seam (Seam3DProtocols & OpenSourceMacOS3DModelCatalog)` --implements--> `Principle VI: Honest Capability Boundaries & Knowledge Graph Currency`  [INFERRED]
  docs/superpowers/plans/2026-12-05-phase1-2d-studio-and-shop-core.md → .specify/memory/constitution.md
- `Custom Dimensions & Optimal Manual Hand-Cut Guides (4 Styles + Dual-Tone + Margin Labels)` --references--> `CutLineStyle Enum (marginTicks, fullThroughLines, sharedCutLines, cornerTicks)`  [INFERRED]
  docs/superpowers/specs/2026-12-05-printcraft-studio-design.md → specs/001-unified-studio-2d-mvp/contracts/LayoutEngineContract.md
- `orderPhotoItemClampsCropZoomAndBoundsAndFlagsZoomBlur()` --calls--> `OrderPhotoItem`  [INFERRED]
  Tests/PrintCraftCoreTests/DomainModelsValidationTests.swift → Sources/PrintCraftCore/Models/OrderPhotoItem.swift
- `foreignKeysAndRecordRoundTripsEnforceRelationalIntegrity()` --calls--> `OrderPhotoItem`  [INFERRED]
  Tests/PrintCraftShopTests/DatabaseMigrationTests.swift → Sources/PrintCraftCore/Models/OrderPhotoItem.swift
- `cutMarkStylesPunchOutAndAvoidInteriors()` --calls--> `RectMm`  [INFERRED]
  Tests/PrintCraft2DEngineTests/GridAndBasicLayoutTests.swift → Sources/PrintCraft2DEngine/Geometry/GeometryTypes.swift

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

## Communities (129 total, 33 thin omitted)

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

### Community 10 - ".solveID3x4"
Cohesion: 0.15
Nodes (11): SpecializedPresetHelper, GridPresetSpec, PhotoboothGeometry, SpecializedTemplateSolver, renderPdfPageToImage(), verifyPolaroidPixelsAndShift(), assertStripConsecutive4Frames(), id3x4AndPolaroidMiniMatchExactCardCounts() (+3 more)

### Community 11 - "Implementation Plan Template"
Cohesion: 0.22
Nodes (7): Requirements Checklist Template, Project Constitution Template, Implementation Plan Template, Spec-Kit Feature Documentation Layout, Feature Specification Template, Functional Requirements, Key Entities & Measurable Outcomes, Task List Template

### Community 12 - "CutLineStyle Enum (marginTicks, fullThroughLines, sharedCutLines, cornerTicks)"
Cohesion: 0.15
Nodes (7): Repeat, Single, Collage & Batch Layout Modes, Contract: PrintCraft2DEngine — Layout & Bin Packing Engine, Grid Layout Mode & Bleed Clamping, SwiftPM Target: PrintCraft2DEngine, US2: 6-Mode Auto Layout, Multi-Size Paper Optimization, Manual Cutting & 1,000-Photo Batch, Task Component: CutMarksGenerator & Manual Cut-Line Styles (T019, T021), Phase 4: US2 Implementation (T019-T024 Layout Solvers, CutMarks & 1,000-Photo Batch)

### Community 13 - ".mmToPt"
Cohesion: 0.16
Nodes (10): CoreText, CalibrationTestSheetError, .errorDescription, paperTooSmallForCalibrationInset, pdfContextCreationFailed, CalibrationTestSheetGenerator, TextAlignment, center (+2 more)

### Community 16 - "Double"
Cohesion: 0.15
Nodes (8): CutMarkAxis, horizontal, vertical, CutMarksGenerator, CutMarkSpan, CutMarkSpanGeometry, UnitConverter, Double

### Community 18 - "StoragePaths"
Cohesion: 0.06
Nodes (21): StoragePaths, .aiTempDir, .backupsDir, .dataRoot, .dbFileURL, .models3DDir, .modelsDir, .orders2DDir (+13 more)

### Community 19 - "MemoryArbiter"
Cohesion: 0.22
Nodes (10): MemoryArbiter, .currentIdleUnloadGenerationForTesting, .currentLoadedHeavyModelId, .hasActiveHeavyLease, activeHeavyLeaseBlocksConcurrentHeavyModelWithModelBusy(), lightweightMultiLeaseWaitsForLastReleaseAndBoundariesHold(), secondHeavyModelEvictsIdleSlotAndEnforcesBudget(), slowHeavyUnloadBlocksConcurrentAcquireWithModelBusy() (+2 more)

### Community 20 - "Sendable"
Cohesion: 0.05
Nodes (80): DpiCheckResult, GeminiConnectorStatus, ViewportShadingMode, clay, studio, wireframe, PrintTemplate, AIEnhancementModelKind (+72 more)

### Community 21 - "PaperSize"
Cohesion: 0.23
Nodes (10): Order3DMetadata, .id, OrderAddonItem, PrinterConfiguration, PrintPreset, ServiceItem, catalogAI3DCustomerBoundsAndCanonicalEnumsRoundTrip(), catalogServicesAndPresetsWithCutLinesRoundTrip() (+2 more)

### Community 22 - "BinRect"
Cohesion: 0.21
Nodes (9): ShelfOrientationPolicy, maxRowFill, minHeight, ShelfStripPacker, ShelfRow, SizeGroup, .frontOrder, .hasRemaining (+1 more)

### Community 24 - "Error"
Cohesion: 0.07
Nodes (27): GeminiCreativeSeamError, connectorDisabled, emptyPrompt, invalidAspectRatio, invalidPrivacyConsent, missingConfirmedAgyBinary, missingKeychainApiKey, phase2NotImplemented (+19 more)

### Community 25 - "ColorSyncError"
Cohesion: 0.11
Nodes (14): ColorSync, ColorSyncError, conversionFailed, .errorDescription, invalidICCProfile, nonCMYKProfile, unreadableProfile, unsupportedProfileExtension (+6 more)

### Community 26 - "OrderPricingLineItem"
Cohesion: 0.18
Nodes (9): PricingUnit, perHeightMm, perPhoto, perSet, perVolumeCm3, OrderPricingBreakdown, OrderPricingLineItem, ReceiptFormatter (+1 more)

### Community 27 - "AIModelCategory"
Cohesion: 0.22
Nodes (4): AIModelCategory, bgRemove, gen3D, upscale2D

### Community 28 - "OrderPhotoItem"
Cohesion: 0.15
Nodes (11): LayoutError, .errorDescription, invalidConfiguration, invalidPaperDimensions, itemExceedsPrintableArea, LayoutSolverSupport, OrientationChoice, .capacity (+3 more)

### Community 29 - "CoreImageAdjustmentPipeline"
Cohesion: 0.05
Nodes (23): CoreImageAdjustmentPipeline, ImagePipelineError, .errorDescription, invalidTargetPixelSize, renderFailed, unreadableSourceImage, ImageProcessingPipelineProtocol, PdfExtractionError (+15 more)

### Community 31 - ".swiftlint.yml"
Cohesion: 0.07
Nodes (27): excluded, file_length, error, warning, force_cast, force_try, force_unwrapping, function_body_length (+19 more)

### Community 32 - "ImageAdjustmentAndDpiTests.swift"
Cohesion: 0.19
Nodes (6): TestImageFixture, TestImageFixtureError, cgContextCreationFailed, iccProfileUnavailable, imageEncodingFailed, pdfCreationFailed

### Community 33 - "Foundation"
Cohesion: 0.11
Nodes (9): Dispatch, Foundation, GRDB, os, PrintCraftCore, PrintCraft2DEngineModule, PrintCraft3DBridgeModule, PrintCraftAIModule (+1 more)

### Community 34 - "DirectPrintManager"
Cohesion: 0.08
Nodes (21): DirectPrintError, calibrationPdfWriteFailed, cancelledByTrialReminder, emptyPdf, .errorDescription, invalidPaperDimensions, passwordProtectedPdf, printOperationCreationFailed (+13 more)

### Community 35 - "LayoutSheetConfiguration"
Cohesion: 0.10
Nodes (23): EdgeInsetsMm, .horizontalTotal, .verticalTotal, LayoutSheetConfiguration, LayoutSolverProtocol, BatchCollector, GridSolver, RepeatSolver (+15 more)

### Community 36 - "RectMm"
Cohesion: 0.08
Nodes (21): CutMarkOutput, CutMarkSegmentKind, cornerTick, fullThrough, marginTick, sharedSeam, CutMarkSegmentMm, PaperRegistry (+13 more)

### Community 37 - ".inMemory"
Cohesion: 0.15
Nodes (16): catalogTemplatesAndPrintersRoundTrip(), fts5CustomerSearchUnder100MsOn2000Customers(), fts5SearchHandlesVietnameseDiacriticsSpecialCharactersAndEmptyQuery(), upsertCustomerPreservesTransactionalCountersWhenEditingProfile(), customersFtsTriggersSyncInsertUpdateDeleteAndDiacritics(), ftsCustomerIds(), migrationsAndSeedDataPopulate5Services4PresetsAnd50SeasonalFrames(), applyColorAdjustmentsToAllItemsUpdatesMetadataNonDestructively() (+8 more)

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
Cohesion: 0.21
Nodes (4): SeedDataProvider, AIModelDescriptor, PresetDescriptor, SeasonalDescriptor

### Community 44 - "PrintCraft2DEngine"
Cohesion: 0.12
Nodes (9): AppKit, Observation, PrintCraft2DEngine, PrintCraftAI, PrintCraftShop, PrintCraftStudioApp, .body, SwiftUI (+1 more)

### Community 46 - "PrintOrder"
Cohesion: 0.08
Nodes (11): PrintOrder, GRDBShopRepository, GRDBShopRepository, ShopRepositoryError, backupFailed, customerNotFound, invalidOrderCode, invalidOrderName (+3 more)

### Community 47 - ".packSorted"
Cohesion: 0.25
Nodes (7): ItemSortOrdering, areaDesc, maxSideDesc, MaxRectsPacker, PackingPlan, PlacedBox, ScoredPlan

### Community 49 - "LayoutConfigSidebarView"
Cohesion: 0.07
Nodes (27): LayoutConfigSidebarView, .applyCalibrationBinding, .batchControls, .bleedBinding, .borderStyleBinding, .cornerRadiusBinding, .customHeightBinding, .customWidthBinding (+19 more)

### Community 50 - "SeasonalFrameMetadata"
Cohesion: 0.11
Nodes (13): SeasonalFrameBundle, SeasonalFrameMetadata, .body, .inspectorContent, TemplateGalleryView, .body, .filteredFrames, .seasonalSection (+5 more)

### Community 51 - "SeedVR2BackendConfiguration"
Cohesion: 0.19
Nodes (3): DefaultTiledSeedVR2Backend, TilePlan, SeedVR2BackendConfiguration

### Community 52 - "Sha256VerifiedDownloader"
Cohesion: 0.15
Nodes (7): ModelTransferClient, Sha256VerifiedDownloader, URLSessionModelTransferClient, InstalledAIModel, .id, downloaderReconcilesExistingModelFilesOnDiskAcrossRestart(), downloaderRejectsChecksumMismatchAndUnpinnedUrls()

### Community 53 - "View"
Cohesion: 0.23
Nodes (6): Canvas1to1View, .activeCutSegments, .activeSheet, .body, .canvasToolbar, .sheetPaginator

### Community 54 - "PrintStylePreset"
Cohesion: 0.11
Nodes (18): CreativeImageRequest, CreativeImageResult, PrintStylePreset, animeWatercolor2D, chibiVinylToy, clayFigurine, .defaultAspectRatio, .defaultDestination (+10 more)

### Community 55 - "UpscaleRequest"
Cohesion: 0.19
Nodes (9): ImageUpscalerProtocol, UpscaleRequest, UpscaleResult, UpscaleTier, fastBatch, seedVR2Restore, SeedVR2MLXUpscaler, seedVR2EnforcesTilingFor7BAndLabColorPreservation() (+1 more)

### Community 56 - "StudioAppStore"
Cohesion: 0.07
Nodes (3): StudioAppStore, StudioAppStore, StudioAppStore

### Community 57 - "StreamingPdfExporter"
Cohesion: 0.21
Nodes (7): PdfExportWarning, StreamingPdfExporter, ExportRunState, SheetRenderContext, PrintColorSpace, cmyk, srgb

### Community 58 - "LabColorMatcher"
Cohesion: 0.22
Nodes (5): LabColor, LabColorMatcher, LabStatistics, RGBABuffer, labColorMatcherRestoresShiftedSkinAndClothTonesUnderTwoDeltaUnits()

### Community 60 - "PhotoWorkspaceView"
Cohesion: 0.13
Nodes (10): PhotoWorkspaceView, .body, .cropItemBinding, .currentSheet, .emptyDropOverlay, .step2IntakeStrip, .telemetryFooter, .upscaleItemBinding (+2 more)

### Community 61 - "StudioAppStore"
Cohesion: 0.12
Nodes (5): PendingDirectPrintJob, StudioAppStore, .lang, .preferences, .preferredColorScheme

### Community 63 - "Seam3DProtocols.swift"
Cohesion: 0.16
Nodes (16): ConnectorKind, cylindricalPeg, dovetail, squareKey, CutRegion, infinitePlane, scopedBoundingBox, JointKind (+8 more)

### Community 64 - "Model3DEngineKind"
Cohesion: 0.10
Nodes (20): MacOS3DModelSpec, .id, .modelId, OpenSourceMacOS3DModelCatalog, Model3DEngineKind, hunyuan3d2MiniTurbo, hunyuan3d2MvTurbo, .localMacOSEngines (+12 more)

### Community 65 - "OrderIntakeService"
Cohesion: 0.20
Nodes (6): IntakeBatchResult, OrderIntakeService, IntakeBatchState, IntakeContext, SkippedIntakeFile, orderIntakeGeneratesCompactThumbnailsAndRespectsStorageModes()

### Community 66 - "AIUpscaleCompareView"
Cohesion: 0.12
Nodes (7): AIUpscaleCompareView, .body, .comparisonCanvas, .controlsRow, .footerRow, .headerRow, .tierModels

### Community 67 - "NavigationShellView"
Cohesion: 0.22
Nodes (5): NavigationShellView, .bannerStrip, .resourceStatusBadge, .sidebarContent, .toolbarContent

### Community 68 - "MacBookResourceMonitor"
Cohesion: 0.23
Nodes (4): MacBookResourceMonitor, MemoryPressureObserver, .isUnderWarningOrCritical, resourceMonitorThrottlesUnderThermalPowerOrMemoryPressure()

### Community 69 - "String"
Cohesion: 0.10
Nodes (7): Environment3DProbe, AIModelHubProtocol, String, IDValidator, idValidatorBlocksPathTraversal(), safeChildURLBlocksTraversalAndPrefixCollision(), updateOrderStatusClearsPurgedAtWhenMovingDeliveredOrderBackToKanban()

### Community 70 - "PrinterCalibrationView"
Cohesion: 0.20
Nodes (6): PrinterCalibrationView, .body, .calibrationCard, .identityAndColorCard, .leftPrinterList, .rightCalibrationForm

### Community 71 - "AIModelInstallStatus"
Cohesion: 0.14
Nodes (13): ModelDownloadProgress, AIModelInstallStatus, corrupted, downloading, notInstalled, phase2Planned, ready, verifying (+5 more)

### Community 72 - "Studio3DStep"
Cohesion: 0.20
Nodes (10): Generation3DRequest, OrthoCameraView, back, front, left, right, TurnaroundSheetCalibration, .isValidSlotOrder (+2 more)

### Community 73 - "AppPreferences"
Cohesion: 0.15
Nodes (13): .paperSurfaceColor, AppearanceMode, dark, light, system, AppPreferences, CanvasSurfacePolicy, MeasurementUnit (+5 more)

### Community 74 - "MockModelTransferClient"
Cohesion: 0.32
Nodes (3): MockModelTransferClient, TransferCallRecorder, downloaderEnforcesTwoXDiskSpaceGuardBeforeTransfer()

### Community 75 - "CustomerCRMView"
Cohesion: 0.26
Nodes (5): CustomerCRMView, .body, .formFields, .leftListPane, .rightDetailPane

### Community 77 - "seamProtocolsSupportSendableStubConformancesAndSandboxSafeProbe"
Cohesion: 0.27
Nodes (4): GeminiConnectorPolicy, GeminiCreativeStudioProtocol, seamProtocolsSupportSendableStubConformancesAndSandboxSafeProbe(), StubGeminiCreativeStudio

### Community 79 - "AppDestination"
Cohesion: 0.17
Nodes (12): AppDestination, backup, crm, .id, kanban, .localizationKey, modelHub, pricing (+4 more)

### Community 80 - "UnifiedModelHubView"
Cohesion: 0.29
Nodes (3): UnifiedModelHubView, .body, .headerBanner

### Community 81 - "CropPanOverlayView"
Cohesion: 0.23
Nodes (7): CropPanOverlayView, .body, .controlsColumn, .dpiBadge, .draftKey, .headerBar, .previewStage

### Community 82 - "BinRect"
Cohesion: 0.18
Nodes (11): BinRect, .area, .maxX, .maxY, .minX, .minY, FreeRectBin, PlacementCandidate (+3 more)

### Community 83 - ".calculate"
Cohesion: 0.20
Nodes (7): ServiceItem, batchRunIsNonBillable(), multiSizeOrderGroupsItemsByEffectiveServiceIdAndRespectsTierPerGroup(), perSetID3x4RoundsUpSetsOfSix(), receiptFormatterFormatsCustomerOrderAndInternalBatchRun(), threeDPricingSeamSupportsHeightMmAndVolumeCm3(), tieredPricingSwitchesAt50PhotosAndCalculatesAddons()

### Community 84 - "AIError"
Cohesion: 0.12
Nodes (16): AIError, checksumMismatch, downloadFailed, .errorDescription, exceedsSafeMemoryBudget, fileSystemError, insufficientDiskSpace, invalidUpscaleRequest (+8 more)

### Community 85 - "Studio3DPreviewView"
Cohesion: 0.24
Nodes (6): Studio3DPreviewView, .body, .environmentProbeCard, .geminiPrivacyGateCard, .honestBoundaryBanner, .openSource3DEnginesCard

### Community 86 - "SelectedItemAndAddonSection"
Cohesion: 0.16
Nodes (11): .body, .step1NewOrderStrip, SelectedItemAndAddonSection, .addonsSection, .body, .printerTargetSection, .selectedItem, .selectedItemSection (+3 more)

### Community 87 - "Studio3DStep"
Cohesion: 0.14
Nodes (9): Generation3DProgressEvent, Generation3DWorkerProtocol, Studio3DStep, step1PromptOptimize, step2Turnaround2x2, step3SliceAndRemoveBg, step4MultimodalViewQA, step5ReconstructAndPostprocess (+1 more)

### Community 88 - "PdfExportWarning"
Cohesion: 0.18
Nodes (7): CalibrationWarning, anisotropicFeedDrift, PdfExportProgress, PdfExportServiceProtocol, PdfExportSummary, PdfRenderOptions, CalibrationShiftMm

### Community 89 - "StorageBackupSettingsView"
Cohesion: 0.25
Nodes (6): .detailContent, StorageBackupSettingsView, .backupCard, .body, .externalRootCard, .purgeCard

### Community 90 - "Seam3DError"
Cohesion: 0.25
Nodes (8): Seam3DError, emptySourceImages, invalidCalibration, invalidProjectID, invalidStepRange, invalidTargetHeight, phase2NotImplemented, phase3NotImplemented

### Community 91 - "SizeMm"
Cohesion: 0.12
Nodes (16): SizeMm, .areaMm2, .swapped, EmptySlotSuggestion, LayoutResult, LayoutSheet, LayoutWarning, Code (+8 more)

### Community 92 - "OnboardingOverlayView"
Cohesion: 0.29
Nodes (5): OnboardingOverlayView, .body, .footerControls, .slideCard, .slides

### Community 93 - "SlotCanvasTile"
Cohesion: 0.22
Nodes (3): SlotCanvasTile, .badgeOverlay, .contentLayer

### Community 94 - "ColorAdjustmentPanelView"
Cohesion: 0.33
Nodes (3): ColorAdjustmentPanelView, .body, .presetButtons

### Community 95 - "UpscalerAndPdfExtractTests.swift"
Cohesion: 0.18
Nodes (7): CryptoKit, AsyncInferenceGate, BackendEventTracker, BlockingSeedVR2Backend, ColorShiftingSeedVR2Backend, seedVR2ReleasesMemoryArbiterSlotOnCancellationAndBlocksConcurrentBusy(), seedVR2TiledPipelinePreservesLabColorAndEvictsPreviousHeavyModel()

### Community 100 - "FastBatchCoreMLUpscaler"
Cohesion: 0.22
Nodes (5): CoreML, DefaultCoreMLFastBatchBackend, FastBatchCoreMLUpscaler, FastBatchInferenceBackend, fastBatchCoreMLUpscalerScales2xAnd4xWithoutMutatingSource()

### Community 101 - "AIModelLease"
Cohesion: 0.31
Nodes (4): AIModelLease, AIResourceError, exceedsSafeMemoryBudget, modelBusy

### Community 102 - "PdfExportError"
Cohesion: 0.13
Nodes (13): PdfExportError, emptyLayout, .errorDescription, invalidPaperDimensions, invalidTargetDpi, missingSourceAsset, pdfContextCreationFailed, unreadablePdfSource (+5 more)

### Community 104 - "IntakeSkipError"
Cohesion: 0.18
Nodes (10): IntakeSkipError, archiveCopyFailed, bookmarkCreationFailed, .errorDescription, fileNotFound, passwordProtectedPDF, thumbnailGenerationFailed, unreadableOrCorruptImage (+2 more)

### Community 105 - "AppLanguage"
Cohesion: 0.16
Nodes (9): AppL10n, .body, .cutLinesSection, .paperAndModeSection, .photoSizeAndBorderSection, .presetsPane, AppLanguage, english (+1 more)

### Community 107 - "KanbanBoardView"
Cohesion: 0.29
Nodes (5): KanbanBoardView, .body, .headerBar, .receiptSheet, .unpaidTotalPill

### Community 109 - "PricingConfigView"
Cohesion: 0.25
Nodes (4): PricingConfigView, .body, .newServiceForm, .servicesPane

### Community 116 - "DomainModelsValidationTests.swift"
Cohesion: 0.31
Nodes (5): orderPhotoItemClampsCropZoomAndBoundsAndFlagsZoomBlur(), orderPhotoItemComputesBlurFlagBelow200Dpi(), printerCalibrationClampsOffsetsToMinus25Through25MmAndValidatesDpi(), printerCalibrationRigidTranslationPreservesCenterAnd1to1Scale(), printOrderComputesUnpaidAmountAndEnforcesBatchInvariants()

### Community 119 - "Studio2DStep"
Cohesion: 0.29
Nodes (7): Studio2DStep, configure, .id, intake, .localizationKey, newOrder, output

### Community 121 - "SeedVR2MLXUpscaler.swift"
Cohesion: 0.33
Nodes (3): MLX, MLXSeedVR2WeightProvider, SeedVR2InferenceBackend

### Community 123 - "MediaKind"
Cohesion: 0.50
Nodes (4): MediaKind, image, pdf, unsupported

## Knowledge Gaps
- **418 isolated node(s):** `Observation`, `studio2D`, `kanban`, `crm`, `pricing` (+413 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 723 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **33 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `.solveID3x4`, `.mmToPt`, `PrintOrderAggregate`, `StoragePaths`, `MemoryArbiter`, `Sendable`, `PaperSize`, `Customer`, `ColorSyncError`, `OrderPricingLineItem`, `AIModelCategory`, `OrderPhotoItem`, `CoreImageAdjustmentPipeline`, `ImageAdjustmentAndDpiTests.swift`, `DirectPrintManager`, `LayoutSheetConfiguration`, `RectMm`, `.inMemory`, `SeedDataProvider`, `PrintOrder`, `AIError`, `LayoutConfigSidebarView`, `SeasonalFrameMetadata`, `Sha256VerifiedDownloader`, `View`, `PrintStylePreset`, `UpscaleRequest`, `StudioAppStore`, `StreamingPdfExporter`, `PhotoWorkspaceView`, `StudioAppStore`, `Seam3DProtocols.swift`, `Model3DEngineKind`, `OrderIntakeService`, `AIUpscaleCompareView`, `NavigationShellView`, `PrinterCalibrationView`, `AIModelInstallStatus`, `Studio3DStep`, `AppPreferences`, `MockModelTransferClient`, `CustomerCRMView`, `seamProtocolsSupportSendableStubConformancesAndSandboxSafeProbe`, `PhotoSourceKind`, `AppDestination`, `UnifiedModelHubView`, `.calculate`, `AIError`, `Studio3DPreviewView`, `SelectedItemAndAddonSection`, `Studio3DStep`, `PdfExportWarning`, `SizeMm`, `OnboardingOverlayView`, `ColorAdjustmentPanelView`, `FastBatchCoreMLUpscaler`, `AIModelLease`, `PdfExportError`, `ModelCatalog`, `IntakeSkipError`, `AppLanguage`, `PurgeReport`, `KanbanBoardView`, `Customer`, `PricingConfigView`, `CloudPrivacyConsentToken`, `Worker3DEnvironmentStatus`, `Studio2DStep`, `DatabaseCodingKey`?**
  _High betweenness centrality (0.271) - this node is a cross-community bridge._
- **What connects `Observation`, `studio2D`, `kanban` to the rest of the system?**
  _418 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `PrintCraftCore Module` be split into smaller, more focused modules?**
  _Cohesion score 0.12433862433862433 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `.solveID3x4`, `.mmToPt`, `MemoryArbiter`, `Sendable`, `PaperSize`, `BinRect`, `OrderPricingLineItem`, `AIModelCategory`, `OrderPhotoItem`, `CoreImageAdjustmentPipeline`, `ImageAdjustmentAndDpiTests.swift`, `LayoutSheetConfiguration`, `RectMm`, `SeedDataProvider`, `PrintOrder`, `.packSorted`, `AIError`, `LayoutConfigSidebarView`, `SeasonalFrameMetadata`, `Sha256VerifiedDownloader`, `View`, `UpscaleRequest`, `StudioAppStore`, `LabColorMatcher`, `StudioAppStore`, `Seam3DProtocols.swift`, `Model3DEngineKind`, `OrderIntakeService`, `AIUpscaleCompareView`, `PrinterCalibrationView`, `AIModelInstallStatus`, `Studio3DStep`, `AppPreferences`, `.drawMarginCutLabelIfFits`, `CropPanOverlayView`, `BinRect`, `SelectedItemAndAddonSection`, `Studio3DStep`, `PdfExportWarning`, `SizeMm`, `SlotCanvasTile`, `ColorAdjustmentPanelView`, `.clamped`, `AIModelLease`, `PdfExportError`, `AppLanguage`, `DomainModelsValidationTests.swift`, `CloudPrivacyConsentToken`, `Worker3DEnvironmentStatus`?**
  _High betweenness centrality (0.104) - this node is a cross-community bridge._
- **Should `PrintCraft Studio Master Roadmap (4 Phases)` be split into smaller, more focused modules?**
  _Cohesion score 0.07207207207207207 - nodes in this community are weakly interconnected._
- **Why does `Foundation` connect `Foundation` to `.mmToPt`, `Double`, `StoragePaths`, `MemoryArbiter`, `Sendable`, `PaperSize`, `BinRect`, `Error`, `ColorSyncError`, `OrderPricingLineItem`, `CoreImageAdjustmentPipeline`, `DirectPrintManager`, `LayoutSheetConfiguration`, `RectMm`, `.inMemory`, `CoreGraphics`, `ProcessMemoryProbe`, `PrintCraft2DEngine`, `Testing`, `.packSorted`, `Sha256VerifiedDownloader`, `UpscaleRequest`, `LabColorMatcher`, `Seam3DProtocols.swift`, `Model3DEngineKind`, `OrderIntakeService`, `String`, `AIModelInstallStatus`, `Studio3DStep`, `AppPreferences`, `seamProtocolsSupportSendableStubConformancesAndSandboxSafeProbe`, `BinRect`, `.calculate`, `PdfExportWarning`, `SizeMm`, `UpscalerAndPdfExtractTests.swift`, `FastBatchCoreMLUpscaler`, `AIModelLease`, `DomainModelsValidationTests.swift`, `PdfAccuracyAndCalibrationTests.swift`, `SeedVR2MLXUpscaler.swift`?**
  _High betweenness centrality (0.029) - this node is a cross-community bridge._
- **Should `common.sh` be split into smaller, more focused modules?**
  _Cohesion score 0.11470985155195682 - nodes in this community are weakly interconnected._