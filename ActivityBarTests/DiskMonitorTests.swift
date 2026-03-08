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
