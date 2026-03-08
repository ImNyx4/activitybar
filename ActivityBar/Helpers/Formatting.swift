import Foundation

extension UInt64 {
    var formattedBytes: String {
        let gb = Double(self) / 1_073_741_824
        if gb >= 1.0 {
            return String(format: "%.1f GB", gb)
        }
        let mb = Double(self) / 1_048_576
        return String(format: "%.0f MB", mb)
    }

    var formattedSpeed: String {
        let gb = Double(self) / 1_073_741_824
        if gb >= 1.0 {
            return String(format: "%.1f GB/s", gb)
        }
        let mb = Double(self) / 1_048_576
        if mb >= 1.0 {
            return String(format: "%.1f MB/s", mb)
        }
        let kb = Double(self) / 1_024
        return String(format: "%.0f KB/s", kb)
    }
}

extension Double {
    var formattedPercent: String {
        "\(Int(self.rounded()))%"
    }
}
