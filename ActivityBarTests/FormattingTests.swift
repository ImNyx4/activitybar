import XCTest
@testable import ActivityBar

final class FormattingTests: XCTestCase {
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

    func testPercentageFormatting() {
        XCTAssertEqual(42.7.formattedPercent, "43%")
        XCTAssertEqual(0.0.formattedPercent, "0%")
        XCTAssertEqual(100.0.formattedPercent, "100%")
    }
}
