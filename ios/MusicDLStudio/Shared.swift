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
