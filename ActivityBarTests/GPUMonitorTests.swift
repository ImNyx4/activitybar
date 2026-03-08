import XCTest
@testable import ActivityBar

final class GPUMonitorTests: XCTestCase {
    func testGPUUtilizationReturnsValue() {
        let monitor = GPUMonitor()
        let usage = monitor.poll()
        XCTAssertGreaterThanOrEqual(usage.utilization, 0)
        XCTAssertLessThanOrEqual(usage.utilization, 100)
    }
}
