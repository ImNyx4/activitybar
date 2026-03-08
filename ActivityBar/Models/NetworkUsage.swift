import Foundation

struct NetworkUsage {
    let downloadSpeed: UInt64
    let uploadSpeed: UInt64

    static let zero = NetworkUsage(downloadSpeed: 0, uploadSpeed: 0)
}
