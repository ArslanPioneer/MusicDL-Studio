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

final class SearchTests:XCTestCase {
    func testFiveSites() throws {
        let urls = try MusicSite.allCases.map { try XCTUnwrap($0.search("夏天 & A+B")) }
        XCTAssertEqual(Set(urls.compactMap(\.host)).count,5)
        for url in urls {
            XCTAssertTrue(url.absoluteString.contains("%26"))
            XCTAssertTrue(url.absoluteString.contains("%2B"))
        }
        XCTAssertNil(MusicSite.qq.search("https://example.org/test.mp3"))
    }
    func testChoices() async throws {
        let list = "#EXTM3U\n#EXTINF:1,A - Song\nhttps://example.org/a-320kbps.mp3\n#EXTINF:1,A - Song\nhttps://example.org/a.flac\n#EXTINF:1,A - Song\nhttps://music.163.com/song?id=1"
        let match = try await PythonCatalog.shared.search("song",lists:[list,list])
        let choices = SongChoices.group(match.results)
        XCTAssertEqual(choices.count,1)
        XCTAssertEqual(choices.first?.files.count,2)
        XCTAssertEqual(choices.first?.pages.count,1)
        XCTAssertTrue(choices.first?.files.first?.variantLabel.contains("320kbps") == true)
    }
}
