import Foundation

/// Errors thrown when acquiring or validating unified-memory slots for AI models.
public enum AIResourceError: Error, Sendable, Equatable {
    case exceedsSafeMemoryBudget
    case modelBusy
}

/// Active resource lease representing an acquired AI model slot in `MemoryArbiter`.
public struct AIModelLease: Sendable, Equatable, Identifiable {
    public let id: UUID
    public let modelId: String
    public let estimatedPeakRamGb: Double
    public let acquiredAt: Date
    public let isHeavyModel: Bool

    public init(
        id: UUID = UUID(),
        modelId: String,
        estimatedPeakRamGb: Double,
        acquiredAt: Date = Date(),
        isHeavyModel: Bool
    ) {
        self.id = id
        self.modelId = modelId
        self.estimatedPeakRamGb = estimatedPeakRamGb
        self.acquiredAt = acquiredAt
        self.isHeavyModel = isHeavyModel
    }
}

/// Arbitrates exclusive unified-memory slots for heavy AI models on 24 GB Apple Silicon systems.
public actor MemoryArbiter {
    /// Models whose peak memory is at or above 2.0 GB run exclusively one at a time.
    public static let heavyModelThresholdGb: Double = 2.0

    public let systemPhysicalMemoryGb: Double
    public let maxSafeAiBudgetGb: Double
    public let idleTimeoutSeconds: TimeInterval

    private var activeHeavyLeaseId: UUID?
    private var loadedHeavyModelId: String?
    private var loadedHeavyUnloadHandler: (@Sendable () async -> Void)?
    private var idleUnloadTask: Task<Void, Never>?
    private var idleUnloadGeneration: UInt64 = 0
    private var isTransitioningHeavySlot = false

    private var activeLightweightSlots: [UUID: (modelId: String, unloadHandler: @Sendable () async -> Void)] = [:]
    private var idleLightweightHandlers: [String: @Sendable () async -> Void] = [:]

    public init(
        systemPhysicalMemoryGb: Double = 24.0,
        maxSafeAiBudgetGb: Double = 17.5,
        idleTimeoutSeconds: TimeInterval = 60.0
    ) {
        let physicalGb = systemPhysicalMemoryGb.isFinite ? max(1.0, systemPhysicalMemoryGb) : 24.0
        let safeBudget = maxSafeAiBudgetGb.isFinite ? min(max(0.0, maxSafeAiBudgetGb), physicalGb) : 17.5
        self.systemPhysicalMemoryGb = physicalGb
        self.maxSafeAiBudgetGb = safeBudget
        self.idleTimeoutSeconds = idleTimeoutSeconds.isFinite ? max(0.0, idleTimeoutSeconds) : 60.0
    }

    deinit {
        idleUnloadTask?.cancel()
    }

    public var currentLoadedHeavyModelId: String? {
        loadedHeavyModelId
    }

    public var hasActiveHeavyLease: Bool {
        activeHeavyLeaseId != nil
    }

    var currentIdleUnloadGenerationForTesting: UInt64 {
        idleUnloadGeneration
    }

    /// Acquires an execution slot for `model`, evicting an idle heavy model if a different heavy model is cached.
    public func acquireSlot(
        for model: InstalledAIModel,
        unloadHandler: @escaping @Sendable () async -> Void
    ) async throws -> AIModelLease {
        let requiredGb = model.estimatedPeakRamGb.isFinite ? max(0.0, model.estimatedPeakRamGb) : .infinity
        guard requiredGb <= maxSafeAiBudgetGb else {
            throw AIResourceError.exceedsSafeMemoryBudget
        }

        let isHeavy = requiredGb >= Self.heavyModelThresholdGb
        guard isHeavy else {
            idleLightweightHandlers.removeValue(forKey: model.modelId)
            let lease = AIModelLease(
                modelId: model.modelId,
                estimatedPeakRamGb: requiredGb,
                isHeavyModel: false
            )
            activeLightweightSlots[lease.id] = (model.modelId, unloadHandler)
            return lease
        }

        guard activeHeavyLeaseId == nil, !isTransitioningHeavySlot else {
            throw AIResourceError.modelBusy
        }

        cancelIdleUnloadTimer()

        if let previousId = loadedHeavyModelId,
           previousId != model.modelId,
           let previousUnload = loadedHeavyUnloadHandler {
            loadedHeavyModelId = nil
            loadedHeavyUnloadHandler = nil
            isTransitioningHeavySlot = true
            defer { isTransitioningHeavySlot = false }
            await previousUnload()
        }

        let lease = AIModelLease(
            modelId: model.modelId,
            estimatedPeakRamGb: requiredGb,
            isHeavyModel: true
        )
        activeHeavyLeaseId = lease.id
        loadedHeavyModelId = model.modelId
        loadedHeavyUnloadHandler = unloadHandler
        return lease
    }

    /// Releases an active lease, keeping the model warm until `idleTimeoutSeconds` or eviction.
    public func releaseSlot(_ lease: AIModelLease) async {
        guard lease.isHeavyModel else {
            if let entry = activeLightweightSlots.removeValue(forKey: lease.id),
               !activeLightweightSlots.values.contains(where: { $0.modelId == entry.modelId }) {
                idleLightweightHandlers[entry.modelId] = entry.unloadHandler
            }
            return
        }

        guard activeHeavyLeaseId == lease.id else {
            return
        }

        activeHeavyLeaseId = nil
        scheduleIdleUnload(forModelId: lease.modelId)
    }

    /// Immediately unloads all currently idle models and cancels any pending idle-unload timer.
    public func unloadAllIdleModels() async {
        cancelIdleUnloadTimer()

        var heavyHandlerToRun: (@Sendable () async -> Void)?
        if activeHeavyLeaseId == nil, !isTransitioningHeavySlot, let heavyHandler = loadedHeavyUnloadHandler {
            loadedHeavyModelId = nil
            loadedHeavyUnloadHandler = nil
            heavyHandlerToRun = heavyHandler
        }

        let lightweightHandlers = Array(idleLightweightHandlers.values)
        idleLightweightHandlers.removeAll()

        if let heavyHandlerToRun {
            isTransitioningHeavySlot = true
            defer { isTransitioningHeavySlot = false }
            await heavyHandlerToRun()
        }

        for handler in lightweightHandlers {
            await handler()
        }
    }

    private func cancelIdleUnloadTimer() {
        idleUnloadTask?.cancel()
        idleUnloadTask = nil
        idleUnloadGeneration &+= 1
    }

    private func scheduleIdleUnload(forModelId modelId: String) {
        cancelIdleUnloadTimer()
        let generation = idleUnloadGeneration
        let timeout = idleTimeoutSeconds
        idleUnloadTask = Task { [weak self] in
            if timeout > 0 {
                try? await Task.sleep(for: .seconds(timeout))
            }
            guard !Task.isCancelled else { return }
            await self?.performScheduledIdleUnloadIfMatching(modelId: modelId, generation: generation)
        }
    }

    func performScheduledIdleUnloadIfMatching(modelId: String, generation: UInt64) async {
        guard generation == idleUnloadGeneration,
              activeHeavyLeaseId == nil,
              !isTransitioningHeavySlot,
              loadedHeavyModelId == modelId else {
            return
        }

        idleUnloadTask = nil
        idleUnloadGeneration &+= 1
        loadedHeavyModelId = nil
        let handler = loadedHeavyUnloadHandler
        loadedHeavyUnloadHandler = nil
        if let handler {
            isTransitioningHeavySlot = true
            defer { isTransitioningHeavySlot = false }
            await handler()
        }
    }
}
