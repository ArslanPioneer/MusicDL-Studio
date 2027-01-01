import SwiftUI

actor PythonCatalog {
    static let shared = PythonCatalog()
    struct Response:Decodable {
        let python:String
        let version:String
        let source:String
        let results:[[String]]
    }
    struct Request:Encodable {
        let query:String
        let lists:[String]
    }
    func search(_ query:String, lists:[String]) throws -> Response {
        let home = Bundle.main.bundleURL.appendingPathComponent("python").path
        let data = try JSONEncoder().encode(Request(query:query,lists:lists))
        guard let ptr = studio_search(home,String(decoding:data,as:UTF8.self)) else {
            throw NSError(domain:"Python",code:1,userInfo:[NSLocalizedDescriptionKey:"无法载入内置 Python 或 musicdl 模块"])
        }
        defer { free(ptr) }
        return try JSONDecoder().decode(Response.self,from:Data(String(cString:ptr).utf8))
    }
    private var cached = [String:(Date,Response)]()
    private var revision:UUID?
    func lookup(_ query:String, revision:UUID) throws -> Response {
        if self.revision != revision { cached.removeAll(); self.revision = revision }
        if let (stamp,value) = cached[query], Date().timeIntervalSince(stamp) < 180 { return value }
        let folder = URL.documentsDirectory
        let urls = try FileManager.default.contentsOfDirectory(at:folder,includingPropertiesForKeys:[.fileSizeKey],options:.skipsHiddenFiles)
        var lists = [String]()
        var bytes = 0
        for url in urls where ["m3u","m3u8"].contains(url.pathExtension.lowercased()) {
            try Task.checkCancellation()
            bytes += try url.resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0
            guard bytes <= 8*1024*1024 else { throw CocoaError(.fileReadTooLarge) }
            let list = try String(contentsOf:url,encoding:.utf8)
            if !list.contains("#EXT-X-") { lists.append(list) }
        }
        let value = try search(query,lists:lists)
        try Task.checkCancellation()
        if cached.count >= 12 { cached.removeAll() }
        if bytes < 1024*1024 && !query.contains("://") { cached[query] = (Date(),value) }
        return value
    }
}

struct PlaylistSearch:View {
    let query:String
    @ObservedObject var deck:Deck
    @ObservedObject var transfers:Transfers
    @Binding var importing:Bool
    @State private var response:PythonCatalog.Response?
    @State private var choices = [SongChoices]()
    @State private var error = ""
    @ViewBuilder func actions(_ audio:AudioSource) -> some View {
        if deck.songs.contains(audio.filename) {
            Button("播放已下载歌曲") { deck.select(audio.filename,[audio.filename]) }
        } else {
            HStack {
                Button("在线播放") { deck.listen(audio) }
                Spacer()
                if let job = transfers.jobs.last(where:{ $0.source == audio }), !job.finished {
                    Text(job.status)
                } else {
                    Button("下载") { transfers.enqueue(audio.url.absoluteString,deck:deck) }
                }
            }.buttonStyle(.borderless)
            Text(audio.url.host ?? "").font(.caption).foregroundStyle(.secondary)
        }
    }
    var body:some View {
        Section("我的授权歌单") {
            Button("导入 M3U / M3U8 歌单") { importing = true }
            if !error.isEmpty { Text(error).foregroundStyle(.red) }
            else if let response {
                if !response.source.isEmpty, let url = URL(string:query) {
                    Link("在\(response.source)打开分享页",destination:url)
                }
                if response.source.isEmpty, let audio = AudioSource(query) {
                    Text(audio.filename)
                    actions(audio)
                } else if response.results.isEmpty {
                    Text("暂无匹配。支持 UTF-8 歌单内已授权的 HTTPS 音频直链。平台曲库请在官网搜索。").font(.footnote)
                }
                ForEach(choices) { song in
                    SongChoiceRow(song:song,deck:deck,transfers:transfers)
                }
            } else { ProgressView("正在读取歌单") }
        }.task(id:query + deck.playlistRevision.uuidString) {
            response = nil
            error = ""
            do {
                try await Task.sleep(nanoseconds:200_000_000)
                let value = try await PythonCatalog.shared.lookup(query,revision:deck.playlistRevision)
                if !Task.isCancelled { choices = SongChoices.group(value.results); response = value }
            } catch { if !Task.isCancelled { self.error = error.localizedDescription } }
        }
    }
}

struct SongChoiceRow:View {
    let song:SongChoices
    @ObservedObject var deck:Deck
    @ObservedObject var transfers:Transfers
    @State private var selected:AudioSource?
    var body:some View {
        VStack(alignment:.leading,spacing:10) {
            Label(song.title,systemImage:"music.note").font(.headline).lineLimit(2)
            ForEach(song.pages.keys.sorted(by:{ $0.absoluteString < $1.absoluteString }),id:\.self) { url in
                Link(song.pages[url] ?? "官网",destination:url)
            }
            if let audio = selected.flatMap({ song.files.contains($0) ? $0 : nil }) ?? song.files.first {
                Menu {
                    ForEach(song.files,id:\.self) { file in
                        Button {
                            selected = file
                        } label: {
                            Label(file.variantLabel,systemImage:file == audio ? "checkmark" : "music.note")
                        }
                    }
                } label: {
                    HStack {
                        Text(audio.variantLabel).lineLimit(2)
                        if song.files.count > 1 { Image(systemName:"chevron.up.chevron.down") }
                    }.font(.subheadline)
                }.disabled(song.files.count == 1)
                HStack {
                    Button { deck.listen(audio) } label: { Label("在线播放",systemImage:"play.fill") }
                    Spacer()
                    if deck.songs.contains(audio.filename) {
                        Button("播放本地文件") { deck.select(audio.filename,[audio.filename]) }
                    } else if let job = transfers.jobs.last(where:{ $0.source == audio }), !job.finished {
                        Text(job.status).font(.caption)
                    } else {
                        Button { transfers.enqueue(audio.url.absoluteString,deck:deck) } label: {
                            Label("下载",systemImage:"arrow.down.circle.fill")
                        }
                    }
                }.buttonStyle(.bordered)
            } else if song.pages.isEmpty {
                Text("歌单中没有可播放的音频直链").font(.caption)
            }
        }.buttonStyle(.borderless).padding(.vertical,5)
    }
}
