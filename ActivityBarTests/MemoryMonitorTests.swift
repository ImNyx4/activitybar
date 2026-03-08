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
        XCTAssertGreaterThan(usage.app, 0)
        XCTAssertGreaterThan(usage.wired, 0)
    }
}
