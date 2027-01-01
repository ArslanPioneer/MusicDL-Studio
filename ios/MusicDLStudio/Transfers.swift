import SwiftUI
import AVFoundation

private final class SecureRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(request.url?.scheme == "https" ? request : nil)
    }
}

@MainActor final class Transfers: ObservableObject {
    struct Job: Identifiable {
        let id = UUID()
        let source:AudioSource
        var status = "等待中"
        var progress:Double?
        var finished = false
        var retry = false
    }
    @Published var jobs = [Job]()
    @Published var notice = ""
    private var running = [UUID:Task<Void,Never>]()
    private let session = URLSession(configuration:.ephemeral,delegate:SecureRedirect(),delegateQueue:nil)
    func enqueue(_ input:String, deck:Deck) {
        var ignored = 0
        for line in input.split(whereSeparator:{ $0.isNewline }) {
            guard let source = AudioSource(String(line)),
                  !jobs.contains(where:{ !$0.finished && $0.source.filename.lowercased() == source.filename.lowercased() }),
                  !deck.songs.contains(source.filename) else { ignored += 1; continue }
            jobs.append(Job(source:source))
        }
        notice = ignored == 0 ? "" : "已跳过 \(ignored) 个无效链接或同名文件"
        pump(deck)
    }
    func cancel(_ id:UUID) {
        if let task = running[id] { task.cancel() }
        else if let i = jobs.firstIndex(where:{ $0.id == id }) {
            jobs[i].finished = true
            jobs[i].retry = true
            jobs[i].status = "已取消"
        }
    }
    func pump(_ deck:Deck) {
        for job in jobs where !job.finished && running[job.id] == nil {
            guard running.count < 3 else { break }
            running[job.id] = Task { await run(job,deck) }
        }
    }
    func run(_ job:Job,_ deck:Deck) async {
        let id = job.id
        let start = ProcessInfo.processInfo.systemUptime
        let url = job.source.url
        let target = deck.file(job.source.filename)
        let monitor = Task {
            var rate = Rate(time:start)
            while !Task.isCancelled {
                try await Task.sleep(nanoseconds:500_000_000)
                let tasks = await session.allTasks
                guard let task = tasks.first(where:{ $0.originalRequest?.url == url }),
                      let i = jobs.firstIndex(where:{ $0.id == id }), !jobs[i].finished else { continue }
                let count = task.countOfBytesReceived
                let total = task.countOfBytesExpectedToReceive
                jobs[i].progress = total > 0 ? min(1,Double(count)/Double(total)) : nil
                if let speed = rate.sample(count,at:ProcessInfo.processInfo.systemUptime) {
                    jobs[i].status = ByteCountFormatter.string(fromByteCount:Int64(speed),countStyle:.file) + "/s"
                }
            }
        }
        var status:String
        var success = false
        do {
            try Task.checkCancellation()
            let (temp,response) = try await session.download(from:url)
            defer { try? FileManager.default.removeItem(at:temp) }
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                throw NSError(domain:"Transfer",code:1,userInfo:[NSLocalizedDescriptionKey:"HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0)"])
            }
            let staged = temp.appendingPathExtension(url.pathExtension)
            try FileManager.default.moveItem(at:temp,to:staged)
            defer { try? FileManager.default.removeItem(at:staged) }
            let asset = AVURLAsset(url:staged)
            let audioTracks = try await asset.loadTracks(withMediaType:.audio)
            guard try await asset.load(.isPlayable), !audioTracks.isEmpty else {
                throw NSError(domain:"Transfer",code:2,userInfo:[NSLocalizedDescriptionKey:"文件中没有可播放的音频"])
            }
            try Task.checkCancellation()
            try FileManager.default.moveItem(at:staged,to:target)
            success = true
            status = String(format:"已保存 · %.2f 秒",ProcessInfo.processInfo.systemUptime-start)
        } catch { status = Task.isCancelled ? "已取消" : error.localizedDescription }
        monitor.cancel()
        if let i = jobs.firstIndex(where:{ $0.id == id }) {
            jobs[i].status = status
            jobs[i].finished = true
            jobs[i].retry = !success
        }
        running[id] = nil
        pump(deck)
        if success { await deck.refresh() }
    }
}

struct TransfersView:View {
    @ObservedObject var deck:Deck
    @StateObject private var model = Transfers()
    @State private var input = ""
    var body:some View {
        NavigationStack {
            List {
                Section("仅限自有或已获下载许可的音频") {
                    TextField("HTTPS 音频直链，每行一条",text:$input,axis:.vertical)
                        .lineLimit(3...8).textInputAutocapitalization(.never).autocorrectionDisabled()
                    Button("加入下载队列") {
                        model.enqueue(input,deck:deck)
                        if model.notice.isEmpty { input = "" }
                    }.disabled(input.isEmpty)
                    if !model.notice.isEmpty { Text(model.notice).foregroundStyle(.secondary) }
                }
                Section("本次任务 · 完成后自动加入音乐库") {
                    ForEach(model.jobs) { job in
                        VStack(alignment:.leading) {
                            Text(job.source.filename).lineLimit(2)
                            if !job.finished { ProgressView(value:job.progress) }
                            HStack {
                                Text(job.status).font(.caption)
                                Spacer()
                                if !job.finished { Button("取消") { model.cancel(job.id) } }
                                else if job.retry {
                                    Button("重试") {
                                        model.jobs.removeAll { $0.id == job.id }
                                        model.enqueue(job.source.url.absoluteString,deck:deck)
                                    }
                                }
                            }
                        }
                    }
                }
            }.navigationTitle("下载").toolbar {
                Button("清除记录") { model.jobs.removeAll { $0.finished } }
                    .disabled(!model.jobs.contains(where:{ $0.finished }))
            }
        }
    }
}
