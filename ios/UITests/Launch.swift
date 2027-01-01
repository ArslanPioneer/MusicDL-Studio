import XCTest
final class Launch:XCTestCase {
    func testHome() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["importMusic"].waitForExistence(timeout:10))
    }
    func testLaunchTime() {
        let app = XCUIApplication()
        measure(metrics:[XCTApplicationLaunchMetric()]) {
            app.launch()
            XCTAssertTrue(app.wait(for:.runningForeground, timeout:15))
            app.terminate()
            XCTAssertTrue(app.wait(for:.notRunning, timeout:15))
        }
    }
}
