import Foundation

struct Library: Codable {
    var favorites = Set<String>()
    var recent = [String]()
    var lists = [String:[String]]()
    var history = [String]()
    var current = ""
    var seconds = 0.0
    var mode = 0
}

struct Line: Identifiable {
    let time: Double
    let text: String
    var id: Int
    static func parse(_ raw: String) -> [Line] {
        var lines = [Line]()
        for row in raw.components(separatedBy: .newlines) {
            let parts = row.components(separatedBy: "]")
            for stamp in parts.dropLast() {
                let pair = stamp.dropFirst().split(separator: ":")
                guard stamp.first == "[", pair.count == 2,
                      let m = Double(pair[0]), let s = Double(pair[1]), m.isFinite, m >= 0, s >= 0, s < 60, (m*60+s).isFinite else { continue }
                lines.append(Line(time:m*60+s, text:parts.last ?? "", id:lines.count))
            }
        }
        return lines.sorted { $0.time < $1.time }
    }
}

struct AudioSource: Hashable {
    let url: URL
    let filename: String
    init?(_ line: String) {
        let value = line.trimmingCharacters(in:.whitespacesAndNewlines)
        guard let url = URL(string:value),
              url.scheme?.lowercased() == "https",
              let host = url.host, !host.isEmpty,
              url.user == nil, url.password == nil, url.fragment == nil,
              ["mp3","flac","m4a","aac","wav","caf","aiff"].contains(url.pathExtension.lowercased())
        else { return nil }
        let name = url.lastPathComponent
        guard !name.hasPrefix("."), !name.contains("/"), !name.contains("\\"),
              name.utf8.count <= 220, name.rangeOfCharacter(from:.controlCharacters) == nil else { return nil }
        self.url = url
        filename = name
    }
}

struct Rate {
    var bytes:Int64 = 0
    var time:TimeInterval
    mutating func sample(_ count:Int64, at now:TimeInterval) -> Double? {
        guard now - time >= 0.4 else { return nil }
        defer { bytes = count; time = now }
        return Double(max(0,count-bytes))/(now-time)
    }
}

enum MusicSite:String,CaseIterable,Identifiable {
    case netease = "网易云音乐"
    case qq = "QQ 音乐"
    case kugou = "酷狗音乐"
    case kuwo = "酷我音乐"
    case migu = "咪咕音乐"
    var id:String { rawValue }
    func search(_ text:String) -> URL? {
        let term = text.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !term.isEmpty, !term.contains("://"), term.count <= 160,
              let value = term.addingPercentEncoding(withAllowedCharacters:.alphanumerics) else { return nil }
        let prefix:String
        switch self {
        case .netease: prefix = "https://music.163.com/#/search/m/?s="
        case .qq: prefix = "https://y.qq.com/n/ryqq/search?w="
        case .kugou: prefix = "https://www.kugou.com/yy/html/search.html#searchType=song&searchKeyWord="
        case .kuwo: prefix = "https://www.kuwo.cn/search/list?key="
        case .migu: prefix = "https://music.migu.cn/v5/#/musicLibrary/search?keyword="
        }
        return URL(string:prefix+value)
    }
}

struct SongChoices:Identifiable {
    let title:String
    var id:String { title }
    var files:[AudioSource] = []
    var pages:[URL:String] = [:]
    static func group(_ rows:[[String]]) -> [Self] {
        var order = [String]()
        var groups = [String:Self]()
        for row in rows where row.count == 3 {
            guard let url = URL(string:row[2]), url.scheme == "https", url.host != nil,
                  url.user == nil, url.password == nil else { continue }
            let title = row[0].trimmingCharacters(in:.whitespacesAndNewlines)
            guard !title.isEmpty else { continue }
            if groups[title] == nil {
                order.append(title)
                groups[title] = Self(title:title)
            }
            if !row[1].isEmpty { groups[title]?.pages[url] = row[1] }
            else if let audio = AudioSource(row[2]) { groups[title]?.files.append(audio) }
        }
        return order.compactMap { groups[$0] }
    }
}

extension AudioSource {
    var variantLabel:String {
        let format = url.pathExtension.uppercased()
        let range = filename.range(of: #"[0-9]{2,4}\s*(kbps|kb/s)"#,options:[.regularExpression,.caseInsensitive])
        let rate = range.map { String(filename[$0]) }
        let detail = rate.map { " · " + $0 } ?? ""
        return format + detail + " · " + filename + " · " + (url.host ?? "")
    }
}
