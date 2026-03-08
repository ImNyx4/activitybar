import XCTest
@testable import ActivityBar

final class NetworkMonitorTests: XCTestCase {
    func testNetworkUsageReturnsValues() {
        let monitor = NetworkMonitor()
        _ = monitor.poll()
        Thread.sleep(forTimeInterval: 0.1)
        let usage = monitor.poll()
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
