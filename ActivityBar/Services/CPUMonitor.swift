import Foundation

final class CPUMonitor {
    private var previousTicks: [(user: UInt64, system: UInt64, idle: UInt64, nice: UInt64)] = []
    private let hostPort = mach_host_self()

    func poll() -> CPUUsage {
        let currentTicks = readPerCoreTicks()
        defer { previousTicks = currentTicks }

        guard !previousTicks.isEmpty, previousTicks.count == currentTicks.count else {
            return .zero
        }

        var totalUser: UInt64 = 0
        var totalSystem: UInt64 = 0
        var totalIdle: UInt64 = 0

        for i in 0..<currentTicks.count {
            let prev = previousTicks[i]
            let curr = currentTicks[i]
            totalUser += curr.user - prev.user
            totalSystem += curr.system - prev.system
            totalIdle += curr.idle - prev.idle
        }

        let totalTicks = totalUser + totalSystem + totalIdle
        guard totalTicks > 0 else { return .zero }

        let user = Double(totalUser) / Double(totalTicks) * 100
        let system = Double(totalSystem) / Double(totalTicks) * 100
        let idle = Double(totalIdle) / Double(totalTicks) * 100

        return CPUUsage(system: system, user: user, idle: idle, totalUsage: user + system)
    }

    func pollPerCore() -> [CPUCoreUsage] {
        let currentTicks = readPerCoreTicks()
        defer { previousTicks = currentTicks }

        guard !previousTicks.isEmpty, previousTicks.count == currentTicks.count else {
            return []
        }

        return (0..<currentTicks.count).map { i in
            let prev = previousTicks[i]
            let curr = currentTicks[i]
            let dUser = curr.user - prev.user
            let dSystem = curr.system - prev.system
            let dIdle = curr.idle - prev.idle
            let total = dUser + dSystem + dIdle
            let usage = total > 0 ? Double(dUser + dSystem) / Double(total) * 100 : 0
            return CPUCoreUsage(id: i, usage: usage)
        }
    }

    private func readPerCoreTicks() -> [(user: UInt64, system: UInt64, idle: UInt64, nice: UInt64)] {
        var cpuCount: natural_t = 0
        var cpuInfo: processor_info_array_t?
        var cpuInfoCount: mach_msg_type_number_t = 0

        let result = host_processor_info(hostPort, PROCESSOR_CPU_LOAD_INFO, &cpuCount, &cpuInfo, &cpuInfoCount)
        guard result == KERN_SUCCESS, let info = cpuInfo else { return [] }

        defer {
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: info), vm_size_t(cpuInfoCount) * vm_size_t(MemoryLayout<integer_t>.size))
        }

        var ticks: [(user: UInt64, system: UInt64, idle: UInt64, nice: UInt64)] = []
        for i in 0..<Int(cpuCount) {
            let offset = Int(CPU_STATE_MAX) * i
            let user = UInt64(info[offset + Int(CPU_STATE_USER)])
            let system = UInt64(info[offset + Int(CPU_STATE_SYSTEM)])
            let idle = UInt64(info[offset + Int(CPU_STATE_IDLE)])
            let nice = UInt64(info[offset + Int(CPU_STATE_NICE)])
            ticks.append((user: user + nice, system: system, idle: idle, nice: nice))
        }
        return ticks
    }
}
