import Foundation

struct CPUUsage {
    let system: Double
    let user: Double
    let idle: Double
    let totalUsage: Double

    static let zero = CPUUsage(system: 0, user: 0, idle: 0, totalUsage: 0)
}

struct CPUCoreUsage: Identifiable {
    let id: Int
    let usage: Double
}
