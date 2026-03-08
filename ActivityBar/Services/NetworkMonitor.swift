import Foundation

final class NetworkMonitor {
    private var previousBytes: (download: UInt64, upload: UInt64)?
    private var previousTime: Date?

    private let excludedPrefixes = ["lo", "bridge", "utun", "awdl", "llw", "gif", "stf", "ap", "anpi", "XHC"]

    func poll() -> NetworkUsage {
        let (download, upload) = readTotalBytes()
        let now = Date()

        defer {
            previousBytes = (download, upload)
            previousTime = now
        }

        guard let prev = previousBytes, let prevTime = previousTime else {
            return .zero
        }

        let elapsed = now.timeIntervalSince(prevTime)
        guard elapsed > 0 else { return .zero }

        let dlDiff = download >= prev.download ? download - prev.download : download
        let ulDiff = upload >= prev.upload ? upload - prev.upload : upload

        let dlSpeed = UInt64(Double(dlDiff) / elapsed)
        let ulSpeed = UInt64(Double(ulDiff) / elapsed)

        return NetworkUsage(downloadSpeed: dlSpeed, uploadSpeed: ulSpeed)
    }

    private func readTotalBytes() -> (download: UInt64, upload: UInt64) {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else { return (0, 0) }
        defer { freeifaddrs(ifaddr) }

        var totalDown: UInt64 = 0
        var totalUp: UInt64 = 0

        var cursor: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while let addr = cursor {
            defer { cursor = addr.pointee.ifa_next }

            guard addr.pointee.ifa_addr.pointee.sa_family == UInt8(AF_LINK) else { continue }

            let name = String(cString: addr.pointee.ifa_name)
            if excludedPrefixes.contains(where: { name.hasPrefix($0) }) { continue }

            let data = unsafeBitCast(addr.pointee.ifa_data, to: UnsafeMutablePointer<if_msghdr>.self)
            let ifData = UnsafeMutableRawPointer(data).load(as: if_data.self)

            totalDown += UInt64(ifData.ifi_ibytes)
            totalUp += UInt64(ifData.ifi_obytes)
        }

        return (totalDown, totalUp)
    }
}
