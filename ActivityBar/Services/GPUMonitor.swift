import Foundation
import IOKit

final class GPUMonitor {
    func poll() -> GPUUsage {
        var iterator: io_iterator_t = 0
        let result = IOServiceGetMatchingServices(
            kIOMainPortDefault,
            IOServiceMatching("IOAccelerator"),
            &iterator
        )
        guard result == kIOReturnSuccess else { return .zero }
        defer { IOObjectRelease(iterator) }

        var service = IOIteratorNext(iterator)
        while service != 0 {
            defer {
                IOObjectRelease(service)
                service = IOIteratorNext(iterator)
            }

            var properties: Unmanaged<CFMutableDictionary>?
            guard IORegistryEntryCreateCFProperties(
                service, &properties, kCFAllocatorDefault, 0
            ) == kIOReturnSuccess,
                  let props = properties?.takeRetainedValue() as? [String: Any],
                  let stats = props["PerformanceStatistics"] as? [String: Any] else {
                continue
            }

            let utilization = stats["Device Utilization %"] as? Int
                ?? stats["GPU Activity(%)"] as? Int
                ?? 0

            return GPUUsage(utilization: min(max(utilization, 0), 100))
        }

        return .zero
    }
}
