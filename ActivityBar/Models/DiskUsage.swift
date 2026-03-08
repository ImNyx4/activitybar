import Foundation

struct VolumeUsage: Identifiable {
    let id = UUID()
    let name: String
    let total: UInt64
    let used: UInt64
    let free: UInt64

    var usedPercentage: Int {
        guard total > 0 else { return 0 }
        return Int((Double(used) / Double(total)) * 100)
    }
}

struct DiskUsage {
    let volumes: [VolumeUsage]
    let readSpeed: UInt64
    let writeSpeed: UInt64

    static let zero = DiskUsage(volumes: [], readSpeed: 0, writeSpeed: 0)
}
