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

        let cached = external + purgeable
        let available = free + speculative + cached
        let used = total > available ? total - available : 0
        let appMemory = internal_ - purgeable

        let pct = total > 0 ? Int((Double(used) / Double(total)) * 100) : 0
        let pressure: MemoryPressure
        if pct > 90 { pressure = .critical }
        else if pct > 75 { pressure = .warning }
        else { pressure = .normal }

        return MemoryUsage(
            total: total, used: used, free: total - used,
            app: appMemory, wired: wired, compressed: compressed,
            pressure: pressure
        )
    }
}
