import Foundation

final class MemoryMonitorService {
    private let hostPort = mach_host_self()

    func poll() -> MemoryUsage {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size
        )

        let result = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(hostPort, HOST_VM_INFO64, $0, &count)
            }
        }

        guard result == KERN_SUCCESS else { return .zero }

        let pageSize = UInt64(vm_kernel_page_size)
        let total = ProcessInfo.processInfo.physicalMemory

        let free = UInt64(stats.free_count) * pageSize
        let speculative = UInt64(stats.speculative_count) * pageSize
        let external = UInt64(stats.external_page_count) * pageSize
        let purgeable = UInt64(stats.purgeable_count) * pageSize
        let wired = UInt64(stats.wire_count) * pageSize
        let compressed = UInt64(stats.compressor_page_count) * pageSize
        let internal_ = UInt64(stats.internal_page_count) * pageSize

        // Activity Monitor formula: speculative is a subset of free, not additive.
        // Purgeable pages are in RAM — they count as "used".
        let available = free + external - speculative
        let used = total > available ? total - available : 0
        let appMemory = internal_ > purgeable ? internal_ - purgeable : 0

        // Use kern.memorystatus_level for real OS-level pressure
        let pressure = Self.readMemoryPressure()

        return MemoryUsage(
            total: total, used: used, free: total - used,
            app: appMemory, wired: wired, compressed: compressed,
            pressure: pressure
        )
    }

    private static func readMemoryPressure() -> MemoryPressure {
        var level: Int32 = 0
        var size = MemoryLayout<Int32>.size
        if sysctlbyname("kern.memorystatus_level", &level, &size, nil, 0) == 0 {
            let pressurePct = 100 - Int(level)
            if pressurePct > 90 { return .critical }
            if pressurePct > 50 { return .warning }
            return .normal
        }
        return .normal
    }
}
