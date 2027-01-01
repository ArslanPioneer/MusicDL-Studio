import XCTest
final class Launch:XCTestCase {
    func testHome() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["importMusic"].waitForExistence(timeout:10))
    }
    func testLaunchTime() {
        measure(metrics:[XCTApplicationLaunchMetric()]) { XCUIApplication().launch() }
    }
}
