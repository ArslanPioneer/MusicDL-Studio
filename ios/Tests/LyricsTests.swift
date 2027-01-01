import XCTest
@testable import MusicDLStudio
final class LyricsTests:XCTestCase {
    func testRepeatedTimes() {
        XCTAssertEqual(Line.parse("[ti:title]\n[00:03.25][00:02]hi").map(\.time),[2,3.25])
    }
}
