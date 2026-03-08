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
        // Give async dispatch time to complete
        let expectation = XCTestExpectation(description: "Refresh completes")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            XCTAssertGreaterThan(vm.memory.total, 0)
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 3)
    }

    func testRotatingText() {
        let vm = SystemViewModel()
        vm.refresh()
        let expectation = XCTestExpectation(description: "Refresh completes")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            vm.refresh()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                let texts = vm.allRotationTexts()
                XCTAssertFalse(texts.isEmpty)
                expectation.fulfill()
            }
        }
        wait(for: [expectation], timeout: 5)
    }
}
