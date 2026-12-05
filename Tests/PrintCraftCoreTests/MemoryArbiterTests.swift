import Foundation
@testable import PrintCraftCore
import Testing

@Test func secondHeavyModelEvictsIdleSlotAndEnforcesBudget() async throws {
    actor UnloadTracker {
        var unloaded: [String] = []
        func mark(_ id: String) { unloaded.append(id) }
    }
    let tracker = UnloadTracker()
    let arbiter = MemoryArbiter(systemPhysicalMemoryGb: 24.0, maxSafeAiBudgetGb: 17.5)
    let seedVR2 = InstalledAIModel.fixture(id: "seedvr2-3b-mlx-int8", peakRamGb: 8.5, requiresTiling: false)
    let hunyuan = InstalledAIModel.fixture(id: "hunyuan3d-2mv-turbo", peakRamGb: 14.0, requiresTiling: false)
    let tooLarge = InstalledAIModel.fixture(id: "huge-20gb", peakRamGb: 20.0, requiresTiling: false)

    let lease1 = try await arbiter.acquireSlot(for: seedVR2) { await tracker.mark(seedVR2.modelId) }
    await arbiter.releaseSlot(lease1)

    let lease2 = try await arbiter.acquireSlot(for: hunyuan) {}
    #expect(await tracker.unloaded == ["seedvr2-3b-mlx-int8"])
    await arbiter.releaseSlot(lease2)

    await #expect(throws: AIResourceError.exceedsSafeMemoryBudget) {
        _ = try await arbiter.acquireSlot(for: tooLarge) {}
    }

    let throttled = MacBookResourceMonitor.recommendedBackgroundConcurrency(
        thermalState: .serious,
        lowPowerModeEnabled: true,
        memoryPressureWarning: false
    )
    #expect(throttled == 1)
}

@Test func activeHeavyLeaseBlocksConcurrentHeavyModelWithModelBusy() async throws {
    let arbiter = MemoryArbiter(systemPhysicalMemoryGb: 24.0, maxSafeAiBudgetGb: 17.5)
    let seedVR2 = InstalledAIModel.fixture(id: "seedvr2-3b-mlx-int8", peakRamGb: 8.5)
    let hunyuan = InstalledAIModel.fixture(id: "hunyuan3d-2mv-turbo", peakRamGb: 14.0)
    let lightweight = InstalledAIModel.fixture(id: "bg-remove-lite", peakRamGb: 1.2)

    let activeLease = try await arbiter.acquireSlot(for: seedVR2) {}

    await #expect(throws: AIResourceError.modelBusy) {
        _ = try await arbiter.acquireSlot(for: hunyuan) {}
    }

    // Lightweight models (< 2.0 GB) are not blocked by heavy exclusivity when within budget.
    let lightLease = try await arbiter.acquireSlot(for: lightweight) {}
    await arbiter.releaseSlot(lightLease)

    await arbiter.releaseSlot(activeLease)

    let nextLease = try await arbiter.acquireSlot(for: hunyuan) {}
    #expect(nextLease.modelId == "hunyuan3d-2mv-turbo")
    await arbiter.releaseSlot(nextLease)
}

@Test func unloadAllIdleModelsAndIdleTimeoutUnloadCachedModel() async throws {
    actor UnloadTracker {
        var unloaded: [String] = []
        func mark(_ id: String) { unloaded.append(id) }
    }

    let tracker = UnloadTracker()
    let arbiter = MemoryArbiter(
        systemPhysicalMemoryGb: 24.0,
        maxSafeAiBudgetGb: 17.5,
        idleTimeoutSeconds: 60.0
    )
    let model = InstalledAIModel.fixture(id: "seedvr2-3b-mlx-int8", peakRamGb: 8.5)

    let lease = try await arbiter.acquireSlot(for: model) { await tracker.mark(model.modelId) }
    await arbiter.releaseSlot(lease)
    #expect(await tracker.unloaded.isEmpty)

    await arbiter.unloadAllIdleModels()
    #expect(await tracker.unloaded == ["seedvr2-3b-mlx-int8"])

    // Calling unloadAllIdleModels again is a no-op once already unloaded.
    await arbiter.unloadAllIdleModels()
    #expect(await tracker.unloaded == ["seedvr2-3b-mlx-int8"])

    // Short idle timeout auto-unloads after release when not re-acquired.
    let shortTimeoutArbiter = MemoryArbiter(
        systemPhysicalMemoryGb: 24.0,
        maxSafeAiBudgetGb: 17.5,
        idleTimeoutSeconds: 0.05
    )
    let shortLease = try await shortTimeoutArbiter.acquireSlot(for: model) {
        await tracker.mark("auto-\(model.modelId)")
    }
    await shortTimeoutArbiter.releaseSlot(shortLease)
    try await Task.sleep(for: .milliseconds(150))
    #expect(await tracker.unloaded == ["seedvr2-3b-mlx-int8", "auto-seedvr2-3b-mlx-int8"])

    // Re-acquiring the same warm model cancels the pending idle-unload timer.
    let warmArbiter = MemoryArbiter(
        systemPhysicalMemoryGb: 24.0,
        maxSafeAiBudgetGb: 17.5,
        idleTimeoutSeconds: 0.08
    )
    let warmLease1 = try await warmArbiter.acquireSlot(for: model) {
        await tracker.mark("warm-\(model.modelId)")
    }
    await warmArbiter.releaseSlot(warmLease1)
    try await Task.sleep(for: .milliseconds(25))
    let warmLease2 = try await warmArbiter.acquireSlot(for: model) {
        await tracker.mark("warm2-\(model.modelId)")
    }
    try await Task.sleep(for: .milliseconds(100))
    #expect(await tracker.unloaded == ["seedvr2-3b-mlx-int8", "auto-seedvr2-3b-mlx-int8"])
    await warmArbiter.releaseSlot(warmLease2)
    await warmArbiter.unloadAllIdleModels()
    #expect(
        await tracker.unloaded == [
            "seedvr2-3b-mlx-int8",
            "auto-seedvr2-3b-mlx-int8",
            "warm2-seedvr2-3b-mlx-int8"
        ]
    )
}

@Test func resourceMonitorThrottlesUnderThermalPowerOrMemoryPressure() async {
    #expect(
        MacBookResourceMonitor.recommendedBackgroundConcurrency(
            thermalState: .nominal,
            lowPowerModeEnabled: false,
            memoryPressureWarning: false
        ) >= 2
    )
    #expect(
        MacBookResourceMonitor.recommendedBackgroundConcurrency(
            thermalState: .nominal,
            lowPowerModeEnabled: false,
            memoryPressureWarning: false
        ) <= 4
    )
    #expect(
        MacBookResourceMonitor.recommendedBackgroundConcurrency(
            thermalState: .fair,
            lowPowerModeEnabled: false,
            memoryPressureWarning: false
        ) == 2
    )
    #expect(
        MacBookResourceMonitor.recommendedBackgroundConcurrency(
            thermalState: .critical,
            lowPowerModeEnabled: false,
            memoryPressureWarning: false
        ) == 1
    )
    #expect(
        MacBookResourceMonitor.recommendedBackgroundConcurrency(
            thermalState: .nominal,
            lowPowerModeEnabled: true,
            memoryPressureWarning: false
        ) == 1
    )
    #expect(
        MacBookResourceMonitor.recommendedBackgroundConcurrency(
            thermalState: .nominal,
            lowPowerModeEnabled: false,
            memoryPressureWarning: true
        ) == 1
    )

    let monitor = MacBookResourceMonitor(enableSystemPressureMonitoring: true)
    let current = await monitor.currentRecommendedBackgroundConcurrency()
    #expect((1...4).contains(current))
    await monitor.setMemoryPressureWarningForTesting(true)
    #expect(await monitor.currentRecommendedBackgroundConcurrency() == 1)
}

@Test func processMemoryProbeReportsPositiveResidentBytesAndPeakDelta() {
    let baseline = ProcessMemoryProbe.residentBytes()
    #expect(baseline > 0)
    #expect(ProcessMemoryProbe.lifetimeResidentPeakBytes() > 0)

    let delta = ProcessMemoryProbe.peakSince(baseline: baseline)
    #expect(delta < 512 * 1024 * 1024)
}

private extension InstalledAIModel {
    static func fixture(
        id: String,
        peakRamGb: Double,
        requiresTiling: Bool = false
    ) -> InstalledAIModel {
        InstalledAIModel(
            modelId: id,
            displayName: id,
            estimatedPeakRamGb: peakRamGb,
            requiresVaeTiling: requiresTiling
        )
    }
}
