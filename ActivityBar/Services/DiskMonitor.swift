import Foundation
import IOKit

final class DiskMonitor {
    private var previousIO: (read: UInt64, write: UInt64)?
    private var previousTime: Date?

    func poll() -> DiskUsage {
        let volumes = readVolumes()
        let io = readDiskIO()
        let now = Date()

        defer {
            previousIO = io
            previousTime = now
        }

        guard let prevIO = previousIO, let prevTime = previousTime else {
            return DiskUsage(volumes: volumes, readSpeed: 0, writeSpeed: 0)
        }

        let elapsed = now.timeIntervalSince(prevTime)
        guard elapsed > 0 else {
            return DiskUsage(volumes: volumes, readSpeed: 0, writeSpeed: 0)
        }

        let readDiff = io.read >= prevIO.read ? io.read - prevIO.read : io.read
        let writeDiff = io.write >= prevIO.write ? io.write - prevIO.write : io.write

        return DiskUsage(
            volumes: volumes,
            readSpeed: UInt64(Double(readDiff) / elapsed),
            writeSpeed: UInt64(Double(writeDiff) / elapsed)
        )
    }

    private func readVolumes() -> [VolumeUsage] {
        let keys: [URLResourceKey] = [
            .volumeNameKey,
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey
        ]

        guard let mountedVolumes = FileManager.default.mountedVolumeURLs(
            includingResourceValuesForKeys: keys,
            options: [.skipHiddenVolumes]
        ) else { return [] }

        return mountedVolumes.compactMap { url in
            guard let values = try? url.resourceValues(forKeys: Set(keys)),
                  let name = values.volumeName,
                  let total = values.volumeTotalCapacity,
                  let available = values.volumeAvailableCapacityForImportantUsage else {
                return nil
            }

            let totalBytes = UInt64(total)
            let freeBytes = UInt64(available)
            let usedBytes = totalBytes > freeBytes ? totalBytes - freeBytes : 0

            return VolumeUsage(name: name, total: totalBytes, used: usedBytes, free: freeBytes)
        }
    }

    private func readDiskIO() -> (read: UInt64, write: UInt64) {
        var iterator: io_iterator_t = 0
        let result = IOServiceGetMatchingServices(
            kIOMainPortDefault,
            IOServiceMatching("IOBlockStorageDriver"),
            &iterator
        )
        guard result == kIOReturnSuccess else { return (0, 0) }
        defer { IOObjectRelease(iterator) }

        var totalRead: UInt64 = 0
        var totalWrite: UInt64 = 0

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
                  let stats = props["Statistics"] as? [String: Any] else {
                continue
            }

            if let read = stats["Bytes (Read)"] as? UInt64 {
                totalRead += read
            }
            if let write = stats["Bytes (Write)"] as? UInt64 {
                totalWrite += write
            }
        }

        return (totalRead, totalWrite)
    }
}
