import AppKit
import Foundation
import Observation
import PrintCraft2DEngine
import PrintCraft3DBridge
import PrintCraftAI
import PrintCraftCore
import PrintCraftShop
import SwiftUI

enum AppDestination: String, CaseIterable, Identifiable {
    case studio2D
    case kanban
    case crm
    case pricing
    case printers
    case modelHub
    case backup
    case studio3D

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .studio2D:
            return "photo.on.rectangle.angled"
        case .kanban:
            return "rectangle.3.group"
        case .crm:
            return "person.2"
        case .pricing:
            return "tag"
        case .printers:
            return "printer"
        case .modelHub:
            return "cpu"
        case .backup:
            return "externaldrive"
        case .studio3D:
            return "cube.transparent"
        }
    }

    var localizationKey: String {
        switch self {
        case .studio2D:
            return "nav.studio2d"
        case .kanban:
            return "nav.kanban"
        case .crm:
            return "nav.crm"
        case .pricing:
            return "nav.pricing"
        case .printers:
            return "nav.printers"
        case .modelHub:
            return "nav.modelhub"
        case .backup:
            return "nav.backup"
        case .studio3D:
            return "nav.studio3d"
        }
    }
}

enum Studio2DStep: Int, CaseIterable, Identifiable {
    case newOrder = 1
    case intake = 2
    case configure = 3
    case output = 4

    var id: Int { rawValue }

    var localizationKey: String {
        "workflow.step\(rawValue)"
    }
}

struct PendingDirectPrintJob: Identifiable {
    let id = UUID()
    let pdfURL: URL
    let printer: PrinterConfiguration
    let copies: Int
    let metadata: DirectPrintJobMetadata
}

@MainActor
@Observable
final class StudioAppStore {
    static let preferencesKey = "com.printcraft.studio.preferences.v1"

    var preferences: AppPreferences {
        didSet {
            persistPreferences()
            rebuildStoragePathsIfNeeded()
        }
    }

    var selectedDestination: AppDestination = .studio2D
    var activeStep: Studio2DStep = .newOrder
    var showInspector: Bool = true
    var showOnboarding: Bool = false

    // Persistence & Core Services
    private(set) var storagePaths: StoragePaths
    private(set) var database: AppDatabase
    private(set) var repository: GRDBShopRepository
    let memoryArbiter: MemoryArbiter
    let resourceMonitor: MacBookResourceMonitor
    let imagePipeline: CoreImageAdjustmentPipeline
    private(set) var modelDownloader: Sha256VerifiedDownloader

    // Active 2D Workspace
    var activeOrder: PrintOrderAggregate?
    var layoutConfig: LayoutSheetConfiguration = .a4Standard()
    var layoutResult: LayoutResult = StudioAppStore.emptyLayoutResult()
    var defaultPhotoWidthMm: Double = 60.0
    var defaultPhotoHeightMm: Double = 90.0
    var selectedSheetIndex: Int = 0
    var selectedSlotId: String?
    var selectedItemId: String?
    var softProofEnabled: Bool = false
    var usePhysical1to1Zoom: Bool = false
    var zoomMultiplier: Double = 1.0

    // Media Caches & Intake Status
    var thumbnailURLsByItemId: [String: URL] = [:]
    var resolvedSourceURLs: [String: URL] = [:]
    var missingSourceItemIds: Set<String> = []
    var skippedIntakeFiles: [SkippedIntakeFile] = []

    // Catalogs & Shop Ops
    var services: [ServiceItem] = []
    var presets: [PrintPreset] = []
    var templates: [PrintTemplate] = []
    var printers: [PrinterConfiguration] = []
    var systemPrinters: [SystemPrinterDescriptor] = []
    var customers: [Customer] = []
    var kanbanOrders: [OrderStatus: [PrintOrderSummary]] = [:]
    var kanbanFilter: KanbanFilter = KanbanFilter()
    var aiModels: [InstalledAIModel] = []
    var modelDownloadProgress: [String: ModelDownloadProgress] = [:]

    // Telemetry & Overlays
    var residentMemoryMb: Double = 0.0
    var recommendedConcurrency: Int = 2
    var isLowPowerMode: Bool = false
    var thermalState: ProcessInfo.ThermalState = .nominal
    var activeHeavyModelId: String?
    var worker3DEnvironment: Worker3DEnvironmentStatus?

    var cropEditItemId: String?
    var upscaleItemId: String?
    var pendingPrintJob: PendingDirectPrintJob?
    var exportProgress: Double?
    var pendingOrderSave: PrintOrder?
    var persistOrderSettingsGeneration: UInt64 = 0
    var persistOrderSettingsTask: Task<Void, Never>?
    var persistItemsTask: Task<Void, Never>?
    var statusBanner: String?
    var errorBanner: String?

    init() {
        let loadedPrefs = Self.loadStoredPreferences()
        let initialPaths = Self.resolveStoragePaths(for: loadedPrefs)
        try? initialPaths.ensureDirectoriesExist()

        let db: AppDatabase
        do {
            db = try AppDatabase(path: initialPaths.dbFileURL.path)
        } catch {
            db = (try? AppDatabase.inMemory()) ?? Self.emergencyInMemoryDB()
        }

        self.preferences = loadedPrefs
        self.storagePaths = initialPaths
        self.database = db
        self.repository = GRDBShopRepository(database: db, storagePaths: initialPaths)
        self.memoryArbiter = MemoryArbiter()
        self.resourceMonitor = MacBookResourceMonitor()
        self.imagePipeline = CoreImageAdjustmentPipeline()
        self.modelDownloader = Sha256VerifiedDownloader(storagePaths: initialPaths)

        Task {
            await bootstrapInitialData()
        }
    }

    var lang: AppLanguage { preferences.language }

    var preferredColorScheme: ColorScheme? {
        switch preferences.appearanceMode {
        case .system:
            return nil
        case .light:
            return .light
        case .dark:
            return .dark
        }
    }

    func t(_ key: String) -> String {
        AppL10n.tr(key, preferences.language)
    }

    func bootstrapInitialData() async {
        await refreshCatalogs()
        await refreshKanban()
        await refreshCustomers(query: "")
        await refreshModelCatalog()
        await refreshResourceTelemetry()
        await refresh3DEnvironment()
        systemPrinters = DirectPrintManager().listSystemPrinters()
        if activeOrder == nil {
            await startDraftOrder()
        }
    }

    func refreshResourceTelemetry() async {
        let bytes = ProcessMemoryProbe.residentBytes()
        residentMemoryMb = Double(bytes) / 1_048_576.0
        let info = ProcessInfo.processInfo
        isLowPowerMode = info.isLowPowerModeEnabled
        thermalState = info.thermalState
        let rawConcurrency = await resourceMonitor.currentRecommendedBackgroundConcurrency()
        recommendedConcurrency = preferences.respectLowPowerMode && isLowPowerMode ? 1 : rawConcurrency
        activeHeavyModelId = await memoryArbiter.currentLoadedHeavyModelId
    }

    func refresh3DEnvironment() async {
        let probe = Environment3DProbe.current(confirmedAgyBinaryPath: preferences.confirmedAgyBinaryPath)
        worker3DEnvironment = await probe.checkEnvironment()
    }

    func clearBanners() {
        statusBanner = nil
        errorBanner = nil
    }

    static func emptyLayoutResult() -> LayoutResult {
        LayoutResult(
            sheets: [],
            totalPlacedPhotos: 0,
            totalSheetCount: 0,
            paperUtilizationPercent: 0.0,
            paperWastePercent: 100.0,
            cutMarksPerSheet: [],
            emptySlotGiftCandidates: [],
            warnings: []
        )
    }
}

private extension StudioAppStore {
    static func loadStoredPreferences() -> AppPreferences {
        guard let data = UserDefaults.standard.data(forKey: preferencesKey),
              let decoded = try? JSONDecoder().decode(AppPreferences.self, from: data) else {
            return .defaultPreferences
        }
        return decoded
    }

    func persistPreferences() {
        if let encoded = try? JSONEncoder().encode(preferences) {
            UserDefaults.standard.set(encoded, forKey: Self.preferencesKey)
        }
    }

    static func resolveStoragePaths(for prefs: AppPreferences) -> StoragePaths {
        guard let bookmark = prefs.externalStorageRootBookmark,
              let resolved = try? SecurityScopedBookmarkService.resolveBookmark(bookmark) else {
            return .standard
        }
        return StoragePaths.standard(externalDataRoot: resolved.url)
    }

    func rebuildStoragePathsIfNeeded() {
        let updated = Self.resolveStoragePaths(for: preferences)
        if updated != storagePaths {
            try? updated.ensureDirectoriesExist()
            storagePaths = updated
            repository = GRDBShopRepository(database: database, storagePaths: updated)
            modelDownloader = Sha256VerifiedDownloader(storagePaths: updated)
            Task { await refreshModelCatalog() }
        }
    }

    static func emergencyInMemoryDB() -> AppDatabase {
        do {
            return try AppDatabase.inMemory()
        } catch {
            fatalError("Unable to initialize SQLite in-memory database: \(error)")
        }
    }
}
