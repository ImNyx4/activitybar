# Activity Bar Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build a macOS menu bar system monitor app (CPU, Memory, GPU, Network, Disk) with rotating status display and clean Apple-style popover UI.

**Architecture:** LSUIElement menu bar app using pure Swift + SwiftUI. Direct Mach/IOKit system calls for accuracy. Single timer drives all monitors on a background queue, results published to main thread. NSStatusItem with rotating text, NSPopover with SwiftUI detail view.

**Tech Stack:** Swift 5.9, SwiftUI, AppKit (NSStatusItem/NSPopover), Mach APIs, IOKit, xcodegen, macOS 13.0+

---

### Task 1: Project Scaffolding

**Files:**
- Create: `project.yml`
- Create: `ActivityBar/Info.plist`
- Create: `ActivityBar/ActivityBarApp.swift`
- Create: `.gitignore`

**Step 1: Create .gitignore**

```
# Xcode
*.xcodeproj
*.xcworkspace
xcuserdata/
build/
DerivedData/
*.pbxuser
*.mode1v3
*.mode2v3
*.perspectivev3
*.hmap
*.ipa
*.dSYM.zip
*.dSYM

# macOS
.DS_Store

# Build
*.o
*.swp
```

**Step 2: Create project.yml**

```yaml
name: ActivityBar
options:
  bundleIdPrefix: com.sihan
  deploymentTarget:
    macOS: "13.0"
  createIntermediateGroups: true
targets:
  ActivityBar:
    type: application
    platform: macOS
    sources:
      - path: ActivityBar
    settings:
      base:
        SWIFT_VERSION: "5.9"
        MACOSX_DEPLOYMENT_TARGET: "13.0"
        PRODUCT_BUNDLE_IDENTIFIER: com.sihan.activitybar
        MARKETING_VERSION: "1.0.0"
        CURRENT_PROJECT_VERSION: "1"
        INFOPLIST_FILE: ActivityBar/Info.plist
        CODE_SIGN_IDENTITY: "-"
        CODE_SIGNING_REQUIRED: "NO"
  ActivityBarTests:
    type: bundle.unit-test
    platform: macOS
    sources:
      - path: ActivityBarTests
    dependencies:
      - target: ActivityBar
    settings:
      base:
        SWIFT_VERSION: "5.9"
        GENERATE_INFOPLIST_FILE: "YES"
        CODE_SIGN_IDENTITY: "-"
        CODE_SIGNING_REQUIRED: "NO"
```

**Step 3: Create Info.plist**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>LSUIElement</key>
    <true/>
    <key>CFBundleName</key>
    <string>Activity Bar</string>
    <key>CFBundleDisplayName</key>
    <string>Activity Bar</string>
    <key>CFBundleShortVersionString</key>
    <string>$(MARKETING_VERSION)</string>
    <key>CFBundleVersion</key>
    <string>$(CURRENT_PROJECT_VERSION)</string>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2026 Sihan. All rights reserved.</string>
</dict>
</plist>
```

**Step 4: Create ActivityBarApp.swift**

```swift
import SwiftUI

@main
struct ActivityBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var menuBarController: MenuBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        menuBarController = MenuBarController()
    }
}
```

**Step 5: Create placeholder MenuBarController so it compiles**

Create `ActivityBar/App/MenuBarController.swift`:

```swift
import AppKit

class MenuBarController {
    private var statusItem: NSStatusItem

    init() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .regular)
            button.title = "AB —"
        }
    }
}
```

**Step 6: Create empty test placeholder**

Create `ActivityBarTests/PlaceholderTests.swift`:

```swift
import XCTest
@testable import ActivityBar

final class PlaceholderTests: XCTestCase {
    func testAppLaunches() {
        XCTAssertTrue(true)
    }
}
```

**Step 7: Generate Xcode project and verify build**

Run:
```bash
cd /Users/sihancheng/Projects/activitybar
xcodegen generate
xcodebuild build -project ActivityBar.xcodeproj -scheme ActivityBar -destination 'platform=macOS' 2>&1 | tail -3
```
Expected: `** BUILD SUCCEEDED **`

**Step 8: Run tests**

Run:
```bash
xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -5
```
Expected: `** TEST SUCCEEDED **`

**Step 9: Commit**

```bash
git add .gitignore project.yml ActivityBar/ ActivityBarTests/
git commit -m "feat: project scaffolding with xcodegen, Info.plist, app entry point"
```

---

### Task 2: Models

**Files:**
- Create: `ActivityBar/Models/CPUUsage.swift`
- Create: `ActivityBar/Models/MemoryUsage.swift`
- Create: `ActivityBar/Models/GPUUsage.swift`
- Create: `ActivityBar/Models/NetworkUsage.swift`
- Create: `ActivityBar/Models/DiskUsage.swift`
- Create: `ActivityBarTests/ModelTests.swift`

**Step 1: Write model tests**

Create `ActivityBarTests/ModelTests.swift`:

```swift
import XCTest
@testable import ActivityBar

final class ModelTests: XCTestCase {
    // MARK: - CPUUsage
    func testCPUUsagePercentageClamped() {
        let cpu = CPUUsage(system: 30, user: 50, idle: 20, totalUsage: 80)
        XCTAssertEqual(cpu.totalUsage, 80)
    }

    func testCPUCoreUsage() {
        let core = CPUCoreUsage(id: 0, usage: 45.5)
        XCTAssertEqual(core.id, 0)
        XCTAssertEqual(core.usage, 45.5, accuracy: 0.01)
    }

    // MARK: - MemoryUsage
    func testMemoryUsedPercentage() {
        let mem = MemoryUsage(
            total: 16_000_000_000, used: 12_000_000_000,
            free: 4_000_000_000, app: 8_000_000_000,
            wired: 2_000_000_000, compressed: 2_000_000_000,
            pressure: .normal
        )
        XCTAssertEqual(mem.usedPercentage, 75)
    }

    func testMemoryUsedPercentageZeroTotal() {
        XCTAssertEqual(MemoryUsage.zero.usedPercentage, 0)
    }

    // MARK: - GPUUsage
    func testGPUUsage() {
        let gpu = GPUUsage(utilization: 42)
        XCTAssertEqual(gpu.utilization, 42)
    }

    // MARK: - NetworkUsage
    func testNetworkUsage() {
        let net = NetworkUsage(downloadSpeed: 1_500_000, uploadSpeed: 200_000)
        XCTAssertEqual(net.downloadSpeed, 1_500_000)
    }

    // MARK: - DiskUsage
    func testDiskSpacePercentage() {
        let vol = VolumeUsage(name: "Macintosh HD", total: 1_000_000_000_000, used: 500_000_000_000, free: 500_000_000_000)
        XCTAssertEqual(vol.usedPercentage, 50)
    }

    func testDiskIO() {
        let disk = DiskUsage(volumes: [], readSpeed: 100_000_000, writeSpeed: 50_000_000)
        XCTAssertEqual(disk.readSpeed, 100_000_000)
    }
}
```

**Step 2: Run tests to verify they fail**

Run:
```bash
xcodegen generate && xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -10
```
Expected: FAIL — types not defined

**Step 3: Implement models**

Create `ActivityBar/Models/CPUUsage.swift`:

```swift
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
```

Create `ActivityBar/Models/MemoryUsage.swift`:

```swift
import Foundation

struct MemoryUsage {
    let total: UInt64
    let used: UInt64
    let free: UInt64
    let app: UInt64
    let wired: UInt64
    let compressed: UInt64
    let pressure: MemoryPressure

    var usedPercentage: Int {
        guard total > 0 else { return 0 }
        return Int((Double(used) / Double(total)) * 100)
    }

    static let zero = MemoryUsage(total: 0, used: 0, free: 0, app: 0, wired: 0, compressed: 0, pressure: .normal)
}

enum MemoryPressure {
    case normal, warning, critical
}
```

Create `ActivityBar/Models/GPUUsage.swift`:

```swift
import Foundation

struct GPUUsage {
    let utilization: Int

    static let zero = GPUUsage(utilization: 0)
}
```

Create `ActivityBar/Models/NetworkUsage.swift`:

```swift
import Foundation

struct NetworkUsage {
    let downloadSpeed: UInt64  // bytes per second
    let uploadSpeed: UInt64    // bytes per second

    static let zero = NetworkUsage(downloadSpeed: 0, uploadSpeed: 0)
}
```

Create `ActivityBar/Models/DiskUsage.swift`:

```swift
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
    let readSpeed: UInt64   // bytes per second
    let writeSpeed: UInt64  // bytes per second

    static let zero = DiskUsage(volumes: [], readSpeed: 0, writeSpeed: 0)
}
```

**Step 4: Run tests to verify they pass**

Run:
```bash
xcodegen generate && xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -5
```
Expected: `** TEST SUCCEEDED **`

**Step 5: Commit**

```bash
git add ActivityBar/Models/ ActivityBarTests/ModelTests.swift
git commit -m "feat: add data models for CPU, Memory, GPU, Network, Disk"
```

---

### Task 3: Formatting Helpers

**Files:**
- Create: `ActivityBar/Helpers/Formatting.swift`
- Create: `ActivityBarTests/FormattingTests.swift`

**Step 1: Write tests**

Create `ActivityBarTests/FormattingTests.swift`:

```swift
import XCTest
@testable import ActivityBar

final class FormattingTests: XCTestCase {
    // MARK: - Bytes
    func testGigabyteFormatting() {
        let bytes: UInt64 = 12_400_000_000
        XCTAssertTrue(bytes.formattedBytes.hasSuffix("GB"))
    }

    func testMegabyteFormatting() {
        let bytes: UInt64 = 890_000_000
        XCTAssertTrue(bytes.formattedBytes.hasSuffix("MB"))
    }

    func testExactOneGB() {
        let bytes: UInt64 = 1_073_741_824
        XCTAssertEqual(bytes.formattedBytes, "1.0 GB")
    }

    func testZeroBytes() {
        let bytes: UInt64 = 0
        XCTAssertEqual(bytes.formattedBytes, "0 MB")
    }

    // MARK: - Speed
    func testSpeedKBps() {
        let speed: UInt64 = 500_000
        XCTAssertTrue(speed.formattedSpeed.contains("KB/s"))
    }

    func testSpeedMBps() {
        let speed: UInt64 = 5_000_000
        XCTAssertTrue(speed.formattedSpeed.contains("MB/s"))
    }

    func testSpeedGBps() {
        let speed: UInt64 = 2_000_000_000
        XCTAssertTrue(speed.formattedSpeed.contains("GB/s"))
    }

    func testSpeedZero() {
        let speed: UInt64 = 0
        XCTAssertEqual(speed.formattedSpeed, "0 KB/s")
    }

    // MARK: - Percentage
    func testPercentageFormatting() {
        XCTAssertEqual(42.7.formattedPercent, "43%")
        XCTAssertEqual(0.0.formattedPercent, "0%")
        XCTAssertEqual(100.0.formattedPercent, "100%")
    }
}
```

**Step 2: Run tests to verify they fail**

Run:
```bash
xcodegen generate && xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -10
```
Expected: FAIL

**Step 3: Implement formatters**

Create `ActivityBar/Helpers/Formatting.swift`:

```swift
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
```

**Step 4: Run tests to verify they pass**

Run:
```bash
xcodegen generate && xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -5
```
Expected: `** TEST SUCCEEDED **`

**Step 5: Commit**

```bash
git add ActivityBar/Helpers/ ActivityBarTests/FormattingTests.swift
git commit -m "feat: add byte, speed, and percentage formatting helpers"
```

---

### Task 4: CPU Monitor

**Files:**
- Create: `ActivityBar/Services/CPUMonitor.swift`
- Create: `ActivityBarTests/CPUMonitorTests.swift`

**Step 1: Write tests**

Create `ActivityBarTests/CPUMonitorTests.swift`:

```swift
import XCTest
@testable import ActivityBar

final class CPUMonitorTests: XCTestCase {
    func testCPUUsageReturnsNonZero() {
        let monitor = CPUMonitor()
        // First call establishes baseline, second computes diff
        _ = monitor.poll()
        Thread.sleep(forTimeInterval: 0.1)
        let usage = monitor.poll()
        // Total should be between 0-100 per core * core count, but totalUsage is aggregate 0-100
        XCTAssertGreaterThanOrEqual(usage.totalUsage, 0)
        XCTAssertLessThanOrEqual(usage.totalUsage, 100)
    }

    func testPerCoreUsageReturnsAllCores() {
        let monitor = CPUMonitor()
        _ = monitor.poll()
        Thread.sleep(forTimeInterval: 0.1)
        let cores = monitor.pollPerCore()
        XCTAssertGreaterThan(cores.count, 0, "Should have at least 1 core")
        for core in cores {
            XCTAssertGreaterThanOrEqual(core.usage, 0)
            XCTAssertLessThanOrEqual(core.usage, 100)
        }
    }

    func testCoreCountMatchesProcessInfo() {
        let monitor = CPUMonitor()
        _ = monitor.poll()
        Thread.sleep(forTimeInterval: 0.1)
        let cores = monitor.pollPerCore()
        XCTAssertEqual(cores.count, ProcessInfo.processInfo.processorCount)
    }
}
```

**Step 2: Run tests to verify they fail**

Run:
```bash
xcodegen generate && xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -10
```
Expected: FAIL

**Step 3: Implement CPUMonitor**

Create `ActivityBar/Services/CPUMonitor.swift`:

```swift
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
```

**Step 4: Run tests to verify they pass**

Run:
```bash
xcodegen generate && xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -5
```
Expected: `** TEST SUCCEEDED **`

**Step 5: Commit**

```bash
git add ActivityBar/Services/CPUMonitor.swift ActivityBarTests/CPUMonitorTests.swift
git commit -m "feat: add CPU monitor with per-core and total usage via host_processor_info"
```

---

### Task 5: Memory Monitor

**Files:**
- Create: `ActivityBar/Services/MemoryMonitor.swift`
- Create: `ActivityBarTests/MemoryMonitorTests.swift`

**Step 1: Write tests**

Create `ActivityBarTests/MemoryMonitorTests.swift`:

```swift
import XCTest
@testable import ActivityBar

final class MemoryMonitorTests: XCTestCase {
    func testSystemMemoryReturnsNonZero() {
        let monitor = MemoryMonitorService()
        let usage = monitor.poll()
        XCTAssertGreaterThan(usage.total, 0)
        XCTAssertGreaterThan(usage.used, 0)
        XCTAssertLessThanOrEqual(usage.used, usage.total)
    }

    func testUsedPercentageIsReasonable() {
        let monitor = MemoryMonitorService()
        let usage = monitor.poll()
        XCTAssertGreaterThan(usage.usedPercentage, 0)
        XCTAssertLessThanOrEqual(usage.usedPercentage, 100)
    }

    func testBreakdownSumsApproximately() {
        let monitor = MemoryMonitorService()
        let usage = monitor.poll()
        // app + wired + compressed should be <= used (compressed may overlap)
        XCTAssertGreaterThan(usage.app, 0)
        XCTAssertGreaterThan(usage.wired, 0)
    }
}
```

**Step 2: Run tests to verify they fail**

Run:
```bash
xcodegen generate && xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -10
```
Expected: FAIL

**Step 3: Implement MemoryMonitorService**

Create `ActivityBar/Services/MemoryMonitor.swift`:

```swift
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
```

**Step 4: Run tests to verify they pass**

Run:
```bash
xcodegen generate && xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -5
```
Expected: `** TEST SUCCEEDED **`

**Step 5: Commit**

```bash
git add ActivityBar/Services/MemoryMonitor.swift ActivityBarTests/MemoryMonitorTests.swift
git commit -m "feat: add memory monitor with Mach VM stats matching Activity Monitor"
```

---

### Task 6: GPU Monitor

**Files:**
- Create: `ActivityBar/Services/GPUMonitor.swift`
- Create: `ActivityBarTests/GPUMonitorTests.swift`

**Step 1: Write tests**

Create `ActivityBarTests/GPUMonitorTests.swift`:

```swift
import XCTest
@testable import ActivityBar

final class GPUMonitorTests: XCTestCase {
    func testGPUUtilizationReturnsValue() {
        let monitor = GPUMonitor()
        let usage = monitor.poll()
        // GPU utilization should be 0-100
        XCTAssertGreaterThanOrEqual(usage.utilization, 0)
        XCTAssertLessThanOrEqual(usage.utilization, 100)
    }
}
```

**Step 2: Run tests to verify they fail**

Run:
```bash
xcodegen generate && xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -10
```
Expected: FAIL

**Step 3: Implement GPUMonitor**

Uses IOKit/IOAccelerator — works on both Intel and Apple Silicon, no private APIs, no bridging header.

Create `ActivityBar/Services/GPUMonitor.swift`:

```swift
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
```

**Step 4: Run tests to verify they pass**

Run:
```bash
xcodegen generate && xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -5
```
Expected: `** TEST SUCCEEDED **`

**Step 5: Commit**

```bash
git add ActivityBar/Services/GPUMonitor.swift ActivityBarTests/GPUMonitorTests.swift
git commit -m "feat: add GPU monitor via IOKit IOAccelerator PerformanceStatistics"
```

---

### Task 7: Network Monitor

**Files:**
- Create: `ActivityBar/Services/NetworkMonitor.swift`
- Create: `ActivityBarTests/NetworkMonitorTests.swift`

**Step 1: Write tests**

Create `ActivityBarTests/NetworkMonitorTests.swift`:

```swift
import XCTest
@testable import ActivityBar

final class NetworkMonitorTests: XCTestCase {
    func testNetworkUsageReturnsValues() {
        let monitor = NetworkMonitor()
        // First poll establishes baseline
        _ = monitor.poll()
        Thread.sleep(forTimeInterval: 0.1)
        let usage = monitor.poll()
        // Speeds should be non-negative
        XCTAssertGreaterThanOrEqual(usage.downloadSpeed, 0)
        XCTAssertGreaterThanOrEqual(usage.uploadSpeed, 0)
    }

    func testFirstPollReturnsZero() {
        let monitor = NetworkMonitor()
        let usage = monitor.poll()
        XCTAssertEqual(usage.downloadSpeed, 0)
        XCTAssertEqual(usage.uploadSpeed, 0)
    }
}
```

**Step 2: Run tests to verify they fail**

Run:
```bash
xcodegen generate && xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -10
```
Expected: FAIL

**Step 3: Implement NetworkMonitor**

Create `ActivityBar/Services/NetworkMonitor.swift`:

```swift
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
```

**Step 4: Run tests to verify they pass**

Run:
```bash
xcodegen generate && xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -5
```
Expected: `** TEST SUCCEEDED **`

**Step 5: Commit**

```bash
git add ActivityBar/Services/NetworkMonitor.swift ActivityBarTests/NetworkMonitorTests.swift
git commit -m "feat: add network monitor via getifaddrs with speed calculation"
```

---

### Task 8: Disk Monitor

**Files:**
- Create: `ActivityBar/Services/DiskMonitor.swift`
- Create: `ActivityBarTests/DiskMonitorTests.swift`

**Step 1: Write tests**

Create `ActivityBarTests/DiskMonitorTests.swift`:

```swift
import XCTest
@testable import ActivityBar

final class DiskMonitorTests: XCTestCase {
    func testDiskSpaceReturnsVolumes() {
        let monitor = DiskMonitor()
        let usage = monitor.poll()
        XCTAssertFalse(usage.volumes.isEmpty, "Should find at least one volume")
    }

    func testDiskSpaceValues() {
        let monitor = DiskMonitor()
        let usage = monitor.poll()
        guard let vol = usage.volumes.first else {
            XCTFail("No volumes found")
            return
        }
        XCTAssertGreaterThan(vol.total, 0)
        XCTAssertGreaterThan(vol.used, 0)
        XCTAssertLessThanOrEqual(vol.used, vol.total)
        XCTAssertGreaterThan(vol.usedPercentage, 0)
        XCTAssertLessThanOrEqual(vol.usedPercentage, 100)
    }

    func testDiskIOReturnsNonNegative() {
        let monitor = DiskMonitor()
        _ = monitor.poll()
        Thread.sleep(forTimeInterval: 0.1)
        let usage = monitor.poll()
        XCTAssertGreaterThanOrEqual(usage.readSpeed, 0)
        XCTAssertGreaterThanOrEqual(usage.writeSpeed, 0)
    }
}
```

**Step 2: Run tests to verify they fail**

Run:
```bash
xcodegen generate && xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -10
```
Expected: FAIL

**Step 3: Implement DiskMonitor**

Create `ActivityBar/Services/DiskMonitor.swift`:

```swift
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
```

**Step 4: Run tests to verify they pass**

Run:
```bash
xcodegen generate && xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -5
```
Expected: `** TEST SUCCEEDED **`

**Step 5: Commit**

```bash
git add ActivityBar/Services/DiskMonitor.swift ActivityBarTests/DiskMonitorTests.swift
git commit -m "feat: add disk monitor with volume space and IOKit IO throughput"
```

---

### Task 9: SystemViewModel

**Files:**
- Create: `ActivityBar/ViewModels/SystemViewModel.swift`
- Create: `ActivityBarTests/SystemViewModelTests.swift`

**Step 1: Write tests**

Create `ActivityBarTests/SystemViewModelTests.swift`:

```swift
import XCTest
@testable import ActivityBar

final class SystemViewModelTests: XCTestCase {
    func testViewModelInitialState() {
        let vm = SystemViewModel()
        XCTAssertEqual(vm.cpu.totalUsage, 0)
        XCTAssertEqual(vm.memory.usedPercentage, 0)
        XCTAssertEqual(vm.gpu.utilization, 0)
        XCTAssertEqual(vm.network.downloadSpeed, 0)
        XCTAssertTrue(vm.disk.volumes.isEmpty)
    }

    func testViewModelRefresh() {
        let vm = SystemViewModel()
        vm.refresh()
        // After refresh, at least memory should be populated
        XCTAssertGreaterThan(vm.memory.total, 0)
    }

    func testRotatingText() {
        let vm = SystemViewModel()
        vm.refresh()
        Thread.sleep(forTimeInterval: 0.2)
        vm.refresh()
        let texts = vm.allRotationTexts()
        XCTAssertFalse(texts.isEmpty)
    }

    func testRotationAdvances() {
        let vm = SystemViewModel()
        vm.refresh()
        Thread.sleep(forTimeInterval: 0.2)
        vm.refresh()
        let first = vm.currentRotationText()
        vm.advanceRotation()
        let second = vm.currentRotationText()
        // If there's more than one enabled metric, they should differ
        if vm.allRotationTexts().count > 1 {
            XCTAssertNotEqual(first, second)
        }
    }
}
```

**Step 2: Run tests to verify they fail**

Run:
```bash
xcodegen generate && xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -10
```
Expected: FAIL

**Step 3: Implement SystemViewModel**

Create `ActivityBar/ViewModels/SystemViewModel.swift`:

```swift
import Foundation
import Combine

final class SystemViewModel: ObservableObject {
    @Published var cpu: CPUUsage = .zero
    @Published var cpuCores: [CPUCoreUsage] = []
    @Published var memory: MemoryUsage = .zero
    @Published var gpu: GPUUsage = .zero
    @Published var network: NetworkUsage = .zero
    @Published var disk: DiskUsage = .zero

    @AppStorage("cpuEnabled") var cpuEnabled = true
    @AppStorage("memoryEnabled") var memoryEnabled = true
    @AppStorage("gpuEnabled") var gpuEnabled = true
    @AppStorage("networkEnabled") var networkEnabled = true
    @AppStorage("diskEnabled") var diskEnabled = true
    @AppStorage("refreshInterval") var refreshInterval: Double = 3.0

    private let cpuMonitor = CPUMonitor()
    private let memoryMonitor = MemoryMonitorService()
    private let gpuMonitor = GPUMonitor()
    private let networkMonitor = NetworkMonitor()
    private let diskMonitor = DiskMonitor()

    private let pollQueue = DispatchQueue(label: "com.sihan.activitybar.poll", qos: .utility)
    private var timer: Timer?
    private var rotationTimer: Timer?
    private var rotationIndex = 0

    func start() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: refreshInterval, repeats: true) { [weak self] _ in
            self?.refresh()
        }
        rotationTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            self?.advanceRotation()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        rotationTimer?.invalidate()
        rotationTimer = nil
    }

    func restart() {
        stop()
        start()
    }

    func refresh() {
        pollQueue.async { [weak self] in
            guard let self else { return }
            let cpu = self.cpuMonitor.poll()
            let cores = self.cpuMonitor.pollPerCore()
            let mem = self.memoryMonitor.poll()
            let gpu = self.gpuMonitor.poll()
            let net = self.networkMonitor.poll()
            let disk = self.diskMonitor.poll()

            DispatchQueue.main.async {
                self.cpu = cpu
                self.cpuCores = cores
                self.memory = mem
                self.gpu = gpu
                self.network = net
                self.disk = disk
            }
        }
    }

    // MARK: - Rotation

    func allRotationTexts() -> [String] {
        var texts: [String] = []
        if cpuEnabled {
            texts.append("CPU \(cpu.totalUsage.formattedPercent)")
        }
        if memoryEnabled {
            texts.append("MEM \(memory.usedPercentage)%")
        }
        if gpuEnabled {
            texts.append("GPU \(gpu.utilization)%")
        }
        if networkEnabled {
            texts.append("↓\(network.downloadSpeed.formattedSpeed) ↑\(network.uploadSpeed.formattedSpeed)")
        }
        if diskEnabled, let vol = disk.volumes.first {
            texts.append("SSD \(vol.usedPercentage)%")
        }
        return texts
    }

    func currentRotationText() -> String {
        let texts = allRotationTexts()
        guard !texts.isEmpty else { return "—" }
        return texts[rotationIndex % texts.count]
    }

    func advanceRotation() {
        let texts = allRotationTexts()
        guard !texts.isEmpty else { return }
        rotationIndex = (rotationIndex + 1) % texts.count
    }
}
```

**Step 4: Run tests to verify they pass**

Run:
```bash
xcodegen generate && xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -5
```
Expected: `** TEST SUCCEEDED **`

**Step 5: Commit**

```bash
git add ActivityBar/ViewModels/ ActivityBarTests/SystemViewModelTests.swift
git commit -m "feat: add SystemViewModel aggregating all monitors with rotation logic"
```

---

### Task 10: MenuBarController with Rotation

**Files:**
- Modify: `ActivityBar/App/MenuBarController.swift`

**Step 1: Implement full MenuBarController**

Replace `ActivityBar/App/MenuBarController.swift`:

```swift
import AppKit
import SwiftUI
import Combine

final class MenuBarController {
    private var statusItem: NSStatusItem
    private var popover: NSPopover
    private let viewModel: SystemViewModel
    private var cancellables = Set<AnyCancellable>()

    init() {
        viewModel = SystemViewModel()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        popover = NSPopover()

        popover.contentSize = NSSize(width: 320, height: 480)
        popover.behavior = .transient
        popover.animates = true

        popover.contentViewController = NSHostingController(
            rootView: PopoverView(viewModel: viewModel)
        )

        if let button = statusItem.button {
            button.font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .regular)
            button.title = "AB —"
            button.action = #selector(togglePopover(_:))
            button.target = self
        }

        // Update menu bar text on any published change
        viewModel.$cpu
            .merge(with: viewModel.$memory.map { _ in CPUUsage.zero })
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateStatusTitle()
            }
            .store(in: &cancellables)

        viewModel.start()
    }

    private func updateStatusTitle() {
        let text = viewModel.currentRotationText()
        if statusItem.button?.title != text {
            statusItem.button?.title = text
        }
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        if popover.isShown {
            popover.performClose(sender)
        } else if let button = statusItem.button {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}
```

**Step 2: Create placeholder PopoverView so it compiles**

Create `ActivityBar/Views/PopoverView.swift`:

```swift
import SwiftUI

struct PopoverView: View {
    @ObservedObject var viewModel: SystemViewModel

    var body: some View {
        VStack {
            Text("Activity Bar")
                .font(.headline)
            Text("CPU: \(viewModel.cpu.totalUsage.formattedPercent)")
            Text("MEM: \(viewModel.memory.usedPercentage)%")
            Text("GPU: \(viewModel.gpu.utilization)%")
        }
        .frame(width: 320, height: 480)
        .padding()
    }
}
```

**Step 3: Build and verify**

Run:
```bash
xcodegen generate && xcodebuild build -project ActivityBar.xcodeproj -scheme ActivityBar -destination 'platform=macOS' 2>&1 | tail -3
```
Expected: `** BUILD SUCCEEDED **`

**Step 4: Commit**

```bash
git add ActivityBar/App/MenuBarController.swift ActivityBar/Views/PopoverView.swift
git commit -m "feat: add MenuBarController with rotating status text and popover"
```

---

### Task 11: Popover Section Views

**Files:**
- Create: `ActivityBar/Views/Components/SectionHeaderView.swift`
- Create: `ActivityBar/Views/Components/UsageBarView.swift`
- Create: `ActivityBar/Views/Components/SparklineView.swift`
- Create: `ActivityBar/Views/CPUSectionView.swift`
- Create: `ActivityBar/Views/MemorySectionView.swift`
- Create: `ActivityBar/Views/GPUSectionView.swift`
- Create: `ActivityBar/Views/NetworkSectionView.swift`
- Create: `ActivityBar/Views/DiskSectionView.swift`
- Modify: `ActivityBar/Views/PopoverView.swift`

**Step 1: Create shared components**

Create `ActivityBar/Views/Components/SectionHeaderView.swift`:

```swift
import SwiftUI

struct SectionHeaderView: View {
    let icon: String
    let title: String
    let value: String

    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .frame(width: 16)
            Text(title)
                .font(.system(size: 12, weight: .medium))
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .regular, design: .monospaced))
                .foregroundStyle(.secondary)
        }
    }
}
```

Create `ActivityBar/Views/Components/UsageBarView.swift`:

```swift
import SwiftUI

struct UsageBarView: View {
    let value: Double  // 0.0 - 1.0
    var color: Color = .accentColor
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: height / 2)
                    .fill(color.opacity(0.15))

                RoundedRectangle(cornerRadius: height / 2)
                    .fill(color)
                    .frame(width: max(0, geo.size.width * min(value, 1.0)))
                    .animation(.easeInOut(duration: 0.3), value: value)
            }
        }
        .frame(height: height)
    }
}

struct SegmentedBarView: View {
    let segments: [(value: Double, color: Color)]  // values are fractions of total
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: height / 2)
                    .fill(Color.primary.opacity(0.08))

                HStack(spacing: 0) {
                    ForEach(0..<segments.count, id: \.self) { i in
                        let seg = segments[i]
                        Rectangle()
                            .fill(seg.color)
                            .frame(width: max(0, geo.size.width * min(seg.value, 1.0)))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: height / 2))
                .animation(.easeInOut(duration: 0.3), value: segments.map(\.value))
            }
        }
        .frame(height: height)
    }
}
```

Create `ActivityBar/Views/Components/SparklineView.swift`:

```swift
import SwiftUI

struct SparklineView: View {
    let data: [Double]
    var color: Color = .accentColor
    var height: CGFloat = 24

    var body: some View {
        GeometryReader { geo in
            let maxVal = max(data.max() ?? 1, 1)
            let points = data.enumerated().map { i, val in
                CGPoint(
                    x: data.count > 1 ? geo.size.width * CGFloat(i) / CGFloat(data.count - 1) : 0,
                    y: geo.size.height * (1 - CGFloat(val / maxVal))
                )
            }

            if points.count > 1 {
                Path { path in
                    path.move(to: points[0])
                    for point in points.dropFirst() {
                        path.addLine(to: point)
                    }
                }
                .stroke(color, lineWidth: 1.5)

                Path { path in
                    path.move(to: CGPoint(x: points[0].x, y: geo.size.height))
                    path.addLine(to: points[0])
                    for point in points.dropFirst() {
                        path.addLine(to: point)
                    }
                    path.addLine(to: CGPoint(x: points.last!.x, y: geo.size.height))
                    path.closeSubpath()
                }
                .fill(color.opacity(0.1))
            }
        }
        .frame(height: height)
    }
}
```

**Step 2: Create section views**

Create `ActivityBar/Views/CPUSectionView.swift`:

```swift
import SwiftUI

struct CPUSectionView: View {
    let usage: CPUUsage
    let cores: [CPUCoreUsage]

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 3), count: 8)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeaderView(
                icon: "cpu",
                title: "CPU",
                value: usage.totalUsage.formattedPercent
            )

            UsageBarView(value: usage.totalUsage / 100, color: cpuColor)

            HStack(spacing: 16) {
                HStack(spacing: 4) {
                    Circle().fill(.blue).frame(width: 6, height: 6)
                    Text("User \(usage.user.formattedPercent)")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 4) {
                    Circle().fill(.red).frame(width: 6, height: 6)
                    Text("System \(usage.system.formattedPercent)")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }

            if !cores.isEmpty {
                LazyVGrid(columns: columns, spacing: 3) {
                    ForEach(cores) { core in
                        UsageBarView(value: core.usage / 100, color: coreColor(core.usage))
                            .frame(height: 12)
                    }
                }
            }
        }
    }

    private var cpuColor: Color {
        if usage.totalUsage > 80 { return .red }
        if usage.totalUsage > 50 { return .yellow }
        return .green
    }

    private func coreColor(_ usage: Double) -> Color {
        if usage > 80 { return .red }
        if usage > 50 { return .orange }
        return .blue
    }
}
```

Create `ActivityBar/Views/MemorySectionView.swift`:

```swift
import SwiftUI

struct MemorySectionView: View {
    let usage: MemoryUsage

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeaderView(
                icon: "memorychip",
                title: "Memory",
                value: "\(usage.usedPercentage)%"
            )

            SegmentedBarView(segments: memorySegments)

            HStack(spacing: 12) {
                legendItem(color: .blue, label: "App", value: usage.app.formattedBytes)
                legendItem(color: .orange, label: "Wired", value: usage.wired.formattedBytes)
                legendItem(color: .purple, label: "Compressed", value: usage.compressed.formattedBytes)
            }

            HStack {
                Text("\(usage.used.formattedBytes) of \(usage.total.formattedBytes)")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                Spacer()
                HStack(spacing: 4) {
                    Circle()
                        .fill(pressureColor)
                        .frame(width: 6, height: 6)
                    Text(pressureText)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var memorySegments: [(value: Double, color: Color)] {
        guard usage.total > 0 else { return [] }
        let t = Double(usage.total)
        return [
            (Double(usage.app) / t, .blue),
            (Double(usage.wired) / t, .orange),
            (Double(usage.compressed) / t, .purple),
        ]
    }

    private var pressureColor: Color {
        switch usage.pressure {
        case .normal: return .green
        case .warning: return .yellow
        case .critical: return .red
        }
    }

    private var pressureText: String {
        switch usage.pressure {
        case .normal: return "Normal"
        case .warning: return "Warning"
        case .critical: return "Critical"
        }
    }

    private func legendItem(color: Color, label: String, value: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text("\(label) \(value)")
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
    }
}
```

Create `ActivityBar/Views/GPUSectionView.swift`:

```swift
import SwiftUI

struct GPUSectionView: View {
    let usage: GPUUsage

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeaderView(
                icon: "gpu",
                title: "GPU",
                value: "\(usage.utilization)%"
            )

            UsageBarView(value: Double(usage.utilization) / 100, color: gpuColor)
        }
    }

    private var gpuColor: Color {
        if usage.utilization > 80 { return .red }
        if usage.utilization > 50 { return .yellow }
        return .green
    }
}
```

Create `ActivityBar/Views/NetworkSectionView.swift`:

```swift
import SwiftUI

struct NetworkSectionView: View {
    let usage: NetworkUsage
    let downloadHistory: [Double]
    let uploadHistory: [Double]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeaderView(
                icon: "network",
                title: "Network",
                value: ""
            )

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("↓ Download")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Text(usage.downloadSpeed.formattedSpeed)
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("↑ Upload")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Text(usage.uploadSpeed.formattedSpeed)
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                }

                Spacer()
            }

            if !downloadHistory.isEmpty {
                SparklineView(data: downloadHistory, color: .blue, height: 20)
            }
        }
    }
}
```

Create `ActivityBar/Views/DiskSectionView.swift`:

```swift
import SwiftUI

struct DiskSectionView: View {
    let usage: DiskUsage

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeaderView(
                icon: "internaldrive",
                title: "Disk",
                value: ""
            )

            ForEach(usage.volumes) { vol in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(vol.name)
                            .font(.system(size: 11))
                        Spacer()
                        Text("\(vol.usedPercentage)%")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                    UsageBarView(value: Double(vol.usedPercentage) / 100, color: diskColor(vol.usedPercentage))
                    HStack {
                        Text("\(vol.used.formattedBytes) used")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(vol.free.formattedBytes) free")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if usage.readSpeed > 0 || usage.writeSpeed > 0 {
                HStack(spacing: 16) {
                    HStack(spacing: 4) {
                        Text("R:")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                        Text(usage.readSpeed.formattedSpeed)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                    HStack(spacing: 4) {
                        Text("W:")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                        Text(usage.writeSpeed.formattedSpeed)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func diskColor(_ percentage: Int) -> Color {
        if percentage > 90 { return .red }
        if percentage > 75 { return .orange }
        return .blue
    }
}
```

**Step 3: Update PopoverView to use sections**

Replace `ActivityBar/Views/PopoverView.swift`:

```swift
import SwiftUI

struct PopoverView: View {
    @ObservedObject var viewModel: SystemViewModel
    @State private var showSettings = false

    var body: some View {
        VStack(spacing: 0) {
            if showSettings {
                SettingsView(viewModel: viewModel, showSettings: $showSettings)
            } else {
                mainContent
            }
        }
        .frame(width: 320)
    }

    private var mainContent: some View {
        ScrollView {
            VStack(spacing: 16) {
                if viewModel.cpuEnabled {
                    CPUSectionView(usage: viewModel.cpu, cores: viewModel.cpuCores)
                    Divider().opacity(0.3)
                }

                if viewModel.memoryEnabled {
                    MemorySectionView(usage: viewModel.memory)
                    Divider().opacity(0.3)
                }

                if viewModel.gpuEnabled {
                    GPUSectionView(usage: viewModel.gpu)
                    Divider().opacity(0.3)
                }

                if viewModel.networkEnabled {
                    NetworkSectionView(
                        usage: viewModel.network,
                        downloadHistory: viewModel.downloadHistory,
                        uploadHistory: viewModel.uploadHistory
                    )
                    Divider().opacity(0.3)
                }

                if viewModel.diskEnabled {
                    DiskSectionView(usage: viewModel.disk)
                }
            }
            .padding(16)
        }
        .safeAreaInset(edge: .bottom) {
            HStack {
                Button(action: { showSettings = true }) {
                    Image(systemName: "gear")
                        .font(.system(size: 12))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)

                Spacer()

                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.plain)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.bar)
        }
    }
}
```

**Step 4: Add sparkline history to SystemViewModel**

Add these properties and update `refresh()` in `ActivityBar/ViewModels/SystemViewModel.swift` — add after the `@Published var disk` line:

```swift
    @Published var downloadHistory: [Double] = []
    @Published var uploadHistory: [Double] = []
    private let maxHistorySize = 60
```

Update the `DispatchQueue.main.async` block in `refresh()` to append history:

Add after `self.network = net`:

```swift
                self.downloadHistory.append(Double(net.downloadSpeed))
                self.uploadHistory.append(Double(net.uploadSpeed))
                if self.downloadHistory.count > self.maxHistorySize {
                    self.downloadHistory.removeFirst()
                }
                if self.uploadHistory.count > self.maxHistorySize {
                    self.uploadHistory.removeFirst()
                }
```

**Step 5: Create placeholder SettingsView**

Create `ActivityBar/Views/SettingsView.swift`:

```swift
import SwiftUI

struct SettingsView: View {
    @ObservedObject var viewModel: SystemViewModel
    @Binding var showSettings: Bool

    var body: some View {
        VStack {
            HStack {
                Button(action: { showSettings = false }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 12))
                }
                .buttonStyle(.plain)

                Text("Settings")
                    .font(.system(size: 14, weight: .medium))

                Spacer()
            }
            Spacer()
            Text("Settings coming next...")
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(16)
        .frame(width: 320, height: 400)
    }
}
```

**Step 6: Build and verify**

Run:
```bash
xcodegen generate && xcodebuild build -project ActivityBar.xcodeproj -scheme ActivityBar -destination 'platform=macOS' 2>&1 | tail -3
```
Expected: `** BUILD SUCCEEDED **`

**Step 7: Commit**

```bash
git add ActivityBar/Views/ ActivityBar/ViewModels/
git commit -m "feat: add popover UI with CPU, Memory, GPU, Network, Disk section views"
```

---

### Task 12: Settings View

**Files:**
- Modify: `ActivityBar/Views/SettingsView.swift`

**Step 1: Implement full SettingsView**

Replace `ActivityBar/Views/SettingsView.swift`:

```swift
import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @ObservedObject var viewModel: SystemViewModel
    @Binding var showSettings: Bool
    @AppStorage("refreshInterval") private var refreshInterval: Double = 3.0
    @AppStorage("launchAtLogin") private var launchAtLogin: Bool = false
    @AppStorage("cpuEnabled") private var cpuEnabled = true
    @AppStorage("memoryEnabled") private var memoryEnabled = true
    @AppStorage("gpuEnabled") private var gpuEnabled = true
    @AppStorage("networkEnabled") private var networkEnabled = true
    @AppStorage("diskEnabled") private var diskEnabled = true

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button(action: { showSettings = false }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 12))
                }
                .buttonStyle(.plain)

                Text("Settings")
                    .font(.system(size: 14, weight: .medium))

                Spacer()
            }
            .padding(.bottom, 4)

            // Refresh interval
            VStack(alignment: .leading, spacing: 8) {
                Text("Refresh Interval")
                    .font(.system(size: 12, weight: .medium))

                Picker("", selection: $refreshInterval) {
                    Text("1s").tag(1.0)
                    Text("2s").tag(2.0)
                    Text("3s").tag(3.0)
                    Text("5s").tag(5.0)
                    Text("10s").tag(10.0)
                }
                .pickerStyle(.segmented)
                .onChange(of: refreshInterval) { _ in
                    viewModel.refreshInterval = refreshInterval
                    viewModel.restart()
                }
            }

            // Metrics
            VStack(alignment: .leading, spacing: 8) {
                Text("Metrics")
                    .font(.system(size: 12, weight: .medium))

                Toggle("CPU", isOn: $cpuEnabled)
                    .toggleStyle(.switch)
                Toggle("Memory", isOn: $memoryEnabled)
                    .toggleStyle(.switch)
                Toggle("GPU", isOn: $gpuEnabled)
                    .toggleStyle(.switch)
                Toggle("Network", isOn: $networkEnabled)
                    .toggleStyle(.switch)
                Toggle("Disk", isOn: $diskEnabled)
                    .toggleStyle(.switch)
            }

            // Launch at login
            Toggle("Launch at Login", isOn: $launchAtLogin)
                .toggleStyle(.switch)
                .onChange(of: launchAtLogin) { newValue in
                    do {
                        if newValue {
                            try SMAppService.mainApp.register()
                        } else {
                            try SMAppService.mainApp.unregister()
                        }
                    } catch {
                        print("Launch at login error: \(error)")
                    }
                }

            Spacer()

            HStack {
                Spacer()
                let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
                Text("Activity Bar v\(version)")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                Spacer()
            }
        }
        .padding(16)
        .frame(width: 320, height: 480)
    }
}
```

**Step 2: Build and verify**

Run:
```bash
xcodegen generate && xcodebuild build -project ActivityBar.xcodeproj -scheme ActivityBar -destination 'platform=macOS' 2>&1 | tail -3
```
Expected: `** BUILD SUCCEEDED **`

**Step 3: Run all tests**

Run:
```bash
xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -5
```
Expected: `** TEST SUCCEEDED **`

**Step 4: Commit**

```bash
git add ActivityBar/Views/SettingsView.swift
git commit -m "feat: add settings view with refresh interval, metric toggles, launch at login"
```

---

### Task 13: Integration, Polish & Cleanup

**Step 1: Delete placeholder test**

Delete `ActivityBarTests/PlaceholderTests.swift`.

**Step 2: Run full build + test suite**

Run:
```bash
xcodegen generate && xcodebuild build -project ActivityBar.xcodeproj -scheme ActivityBar -destination 'platform=macOS' 2>&1 | tail -3
```

Run:
```bash
xcodebuild test -project ActivityBar.xcodeproj -scheme ActivityBarTests -destination 'platform=macOS' 2>&1 | tail -5
```
Expected: Both `** SUCCEEDED **`

**Step 3: Launch the app and visually verify**

Run:
```bash
xcodebuild build -project ActivityBar.xcodeproj -scheme ActivityBar -configuration Debug -derivedDataPath build/derived && open build/derived/Build/Products/Debug/ActivityBar.app
```

Verify:
- Menu bar shows rotating text (CPU X% → MEM X% → GPU X% → ...)
- Clicking opens popover with all sections
- Settings gear works
- Quit button works

**Step 4: Delete the research file created by subagent**

```bash
rm -f /Users/sihancheng/Projects/activitybar/docs/system-monitoring-apis.swift
```

**Step 5: Commit**

```bash
git add -A
git commit -m "chore: cleanup placeholders, finalize integration"
```

---

## File Inventory

| File | Purpose |
|-|-|
| `project.yml` | xcodegen config |
| `.gitignore` | Git ignores |
| `ActivityBar/Info.plist` | LSUIElement, version |
| `ActivityBar/ActivityBarApp.swift` | @main entry point |
| `ActivityBar/App/MenuBarController.swift` | NSStatusItem + popover + rotation |
| `ActivityBar/Models/CPUUsage.swift` | CPU data struct |
| `ActivityBar/Models/MemoryUsage.swift` | Memory data struct + pressure enum |
| `ActivityBar/Models/GPUUsage.swift` | GPU data struct |
| `ActivityBar/Models/NetworkUsage.swift` | Network speed struct |
| `ActivityBar/Models/DiskUsage.swift` | Volume + disk IO structs |
| `ActivityBar/Services/CPUMonitor.swift` | host_processor_info polling |
| `ActivityBar/Services/MemoryMonitor.swift` | host_statistics64 polling |
| `ActivityBar/Services/GPUMonitor.swift` | IOKit IOAccelerator polling |
| `ActivityBar/Services/NetworkMonitor.swift` | getifaddrs speed calc |
| `ActivityBar/Services/DiskMonitor.swift` | Volume space + IOKit IO |
| `ActivityBar/ViewModels/SystemViewModel.swift` | Aggregator + rotation + history |
| `ActivityBar/Views/PopoverView.swift` | Main popover container |
| `ActivityBar/Views/CPUSectionView.swift` | CPU section UI |
| `ActivityBar/Views/MemorySectionView.swift` | Memory section UI |
| `ActivityBar/Views/GPUSectionView.swift` | GPU section UI |
| `ActivityBar/Views/NetworkSectionView.swift` | Network section UI |
| `ActivityBar/Views/DiskSectionView.swift` | Disk section UI |
| `ActivityBar/Views/SettingsView.swift` | Preferences panel |
| `ActivityBar/Views/Components/SectionHeaderView.swift` | Reusable section header |
| `ActivityBar/Views/Components/UsageBarView.swift` | Progress bar + segmented bar |
| `ActivityBar/Views/Components/SparklineView.swift` | Mini line chart |
| `ActivityBar/Helpers/Formatting.swift` | Byte/speed/percent formatters |
| `ActivityBarTests/ModelTests.swift` | Model unit tests |
| `ActivityBarTests/FormattingTests.swift` | Formatter unit tests |
| `ActivityBarTests/CPUMonitorTests.swift` | CPU monitor tests |
| `ActivityBarTests/MemoryMonitorTests.swift` | Memory monitor tests |
| `ActivityBarTests/GPUMonitorTests.swift` | GPU monitor tests |
| `ActivityBarTests/NetworkMonitorTests.swift` | Network monitor tests |
| `ActivityBarTests/DiskMonitorTests.swift` | Disk monitor tests |
| `ActivityBarTests/SystemViewModelTests.swift` | ViewModel tests |
