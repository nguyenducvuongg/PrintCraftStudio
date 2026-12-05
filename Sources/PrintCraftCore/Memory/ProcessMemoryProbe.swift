import Darwin

/// Reads real process memory footprint and peak metrics via Mach `task_info` (`TASK_VM_INFO`).
public enum ProcessMemoryProbe {
    /// Returns the current process physical memory footprint in bytes (`phys_footprint`, fallback `resident_size`).
    public static func residentBytes() -> UInt64 {
        guard let info = readTaskVMInfo() else { return 0 }
        return info.phys_footprint > 0 ? UInt64(info.phys_footprint) : UInt64(info.resident_size)
    }

    /// Returns the instantaneous memory growth in bytes above `baseline` (`current > baseline ? current - baseline : 0`).
    /// Streaming callers should sample per iteration and take the maximum across iterations to capture transient peaks.
    public static func peakSince(baseline: UInt64) -> UInt64 {
        let current = residentBytes()
        return current > baseline ? current - baseline : 0
    }

    /// Returns the Mach `resident_size_peak` metric in bytes for lifetime resident peak diagnostics.
    public static func lifetimeResidentPeakBytes() -> UInt64 {
        guard let info = readTaskVMInfo() else { return 0 }
        return UInt64(info.resident_size_peak)
    }

    private static func readTaskVMInfo() -> task_vm_info_data_t? {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(
            MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size
        )
        let result: kern_return_t = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPointer in
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), intPointer, &count)
            }
        }
        return result == KERN_SUCCESS ? info : nil
    }
}
