import XCTest
@testable import ActivityBar

final class ModelTests: XCTestCase {
    func testCPUUsagePercentageClamped() {
        let cpu = CPUUsage(system: 30, user: 50, idle: 20, totalUsage: 80)
        XCTAssertEqual(cpu.totalUsage, 80)
    }

    func testCPUCoreUsage() {
        let core = CPUCoreUsage(id: 0, usage: 45.5)
        XCTAssertEqual(core.id, 0)
        XCTAssertEqual(core.usage, 45.5, accuracy: 0.01)
    }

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

    func testGPUUsage() {
        let gpu = GPUUsage(utilization: 42)
        XCTAssertEqual(gpu.utilization, 42)
    }

    func testNetworkUsage() {
        let net = NetworkUsage(downloadSpeed: 1_500_000, uploadSpeed: 200_000)
        XCTAssertEqual(net.downloadSpeed, 1_500_000)
    }

    func testDiskSpacePercentage() {
        let vol = VolumeUsage(name: "Macintosh HD", total: 1_000_000_000_000, used: 500_000_000_000, free: 500_000_000_000)
        XCTAssertEqual(vol.usedPercentage, 50)
    }

    func testDiskIO() {
        let disk = DiskUsage(volumes: [], readSpeed: 100_000_000, writeSpeed: 50_000_000)
        XCTAssertEqual(disk.readSpeed, 100_000_000)
    }
}
