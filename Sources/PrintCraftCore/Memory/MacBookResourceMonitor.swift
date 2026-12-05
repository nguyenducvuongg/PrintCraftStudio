import Dispatch
import Foundation
import os

/// Monitors thermal state, Low Power Mode, and system memory pressure to throttle background export concurrency.
public actor MacBookResourceMonitor {
    private let pressureObserver: MemoryPressureObserver?
    private var manualMemoryPressureWarning = false

    public init(enableSystemPressureMonitoring: Bool = true) {
        self.pressureObserver = enableSystemPressureMonitoring ? MemoryPressureObserver() : nil
    }

    /// Computes safe background worker concurrency (1 under stress/low-power, 2–4 under nominal conditions).
    public static func recommendedBackgroundConcurrency(
        thermalState: ProcessInfo.ThermalState,
        lowPowerModeEnabled: Bool,
        memoryPressureWarning: Bool
    ) -> Int {
        if memoryPressureWarning || lowPowerModeEnabled || thermalState == .serious || thermalState == .critical {
            return 1
        }
        if thermalState == .fair {
            return 2
        }
        let cores = ProcessInfo.processInfo.activeProcessorCount
        return min(4, max(2, cores / 2))
    }

    /// Returns whether system memory pressure (or a test override) is currently warning or critical.
    public func currentMemoryPressureWarning() -> Bool {
        manualMemoryPressureWarning || (pressureObserver?.isUnderWarningOrCritical ?? false)
    }

    /// Reads live `ProcessInfo` thermal/power state and memory pressure to return recommended concurrency.
    public func currentRecommendedBackgroundConcurrency() -> Int {
        let info = ProcessInfo.processInfo
        return Self.recommendedBackgroundConcurrency(
            thermalState: info.thermalState,
            lowPowerModeEnabled: info.isLowPowerModeEnabled,
            memoryPressureWarning: currentMemoryPressureWarning()
        )
    }

    func setMemoryPressureWarningForTesting(_ warning: Bool) {
        manualMemoryPressureWarning = warning
    }
}

private final class MemoryPressureObserver: @unchecked Sendable {
    private let source: DispatchSourceMemoryPressure
    private let flag = OSAllocatedUnfairLock(initialState: false)

    init() {
        let queue = DispatchQueue(label: "com.printcraft.studio.memory-pressure", qos: .utility)
        let pressureSource = DispatchSource.makeMemoryPressureSource(
            eventMask: [.normal, .warning, .critical],
            queue: queue
        )
        self.source = pressureSource
        pressureSource.setEventHandler { [weak self] in
            guard let self else { return }
            let event = self.source.data
            let isWarning = event.contains(.warning) || event.contains(.critical)
            self.flag.withLock { $0 = isWarning }
        }
        pressureSource.resume()
    }

    deinit {
        source.cancel()
    }

    var isUnderWarningOrCritical: Bool {
        flag.withLock { $0 }
    }
}
