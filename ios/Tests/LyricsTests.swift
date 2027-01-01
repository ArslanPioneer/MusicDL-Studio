import XCTest
@testable import MusicDLStudio
final class LyricsTests:XCTestCase {
    func testRepeatedTimes() {
        XCTAssertEqual(Line.parse("[ti:title]\n[00:03.25][00:02]hi").map(\.time),[2,3.25])
    }
}

final class PythonTests:XCTestCase {
    func testEmbeddedMusicDL() async throws {
        let result = try await PythonCatalog.shared.search("钢琴",lists:["#EXTM3U\n#EXTINF:1,钢琴\nhttps://example.org/one.mp3\nhttps://example.org/two.mp3"])
        XCTAssertEqual(result.version,"2.14.2")
        XCTAssertTrue(result.python.hasPrefix("3.13."))
        XCTAssertEqual(result.results,[["钢琴","","https://example.org/one.mp3"]])
        print("Embedded CPython",result.python,"musicdl",result.version)
        for domain in ["music.163.com","y.qq.com","kugou.com","kuwo.cn","music.migu.cn"] {
            let match = try await PythonCatalog.shared.search("https://"+domain,lists:[])
            XCTAssertFalse(match.source.isEmpty)
        }
    }
}
