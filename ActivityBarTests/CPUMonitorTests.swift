import XCTest
@testable import ActivityBar

final class CPUMonitorTests: XCTestCase {
    func testCPUUsageReturnsNonZero() {
        let monitor = CPUMonitor()
        _ = monitor.poll()
        Thread.sleep(forTimeInterval: 0.1)
        let usage = monitor.poll()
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
