import SwiftUI
import AVFoundation
import MediaPlayer
import AVKit
import UniformTypeIdentifiers

@MainActor final class Deck: ObservableObject {
    @Published var db = (try? JSONDecoder().decode(Library.self, from: UserDefaults.standard.data(forKey:"library") ?? Data())) ?? Library()
    @Published var songs = [String]()
    @Published var queue = [String]()
    @Published var position = 0.0
    @Published var duration = 0.0
    @Published var playing = false
    @Published var art: UIImage?
    @Published var lyrics = [Line]()
    @Published var error = ""
    @Published var update: Release?
    @Published var stream:AudioSource?
    let player = AVPlayer()
    var observer: Any?
    var resume = false
    var started: Date?
    nonisolated static let folder = URL.documentsDirectory
    nonisolated static let formats = ["mp3","flac","aac","m4a","wav","aiff","caf"]
    func file(_ song:String) -> URL { Self.folder.appendingPathComponent(song) }
    func save() {
        if stream == nil { db.seconds = position }
        var persisted = db
        if stream != nil { persisted.current = ""; persisted.seconds = 0 }
        UserDefaults.standard.set(try? JSONEncoder().encode(persisted), forKey:"library")
    }
    init() {
        let center = NotificationCenter.default
        center.addObserver(self, selector:#selector(ended), name:AVPlayerItem.didPlayToEndTimeNotification, object:nil)
        center.addObserver(self, selector:#selector(interrupted), name:AVAudioSession.interruptionNotification, object:nil)
        center.addObserver(self, selector:#selector(route), name:AVAudioSession.routeChangeNotification, object:nil)
        let remote = MPRemoteCommandCenter.shared()
        func bind(_ command: MPRemoteCommand, _ body: @escaping @MainActor (Deck)->Void) {
            command.addTarget { [weak self] _ in
                Task { @MainActor in if let self { body(self) } }
                return .success
            }
        }
        bind(remote.playCommand) { $0.play() }
        bind(remote.pauseCommand) { $0.pause() }
        bind(remote.togglePlayPauseCommand) { $0.toggle() }
        bind(remote.nextTrackCommand) { $0.step(1) }
        bind(remote.previousTrackCommand) { $0.step(-1) }
        observer = player.addPeriodicTimeObserver(forInterval:CMTime(seconds:0.25,preferredTimescale:600), queue:.main) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }
    @objc func ended(_ n: Notification) {
        guard let item = n.object as? AVPlayerItem, item === player.currentItem else { return }
        if db.mode == 1 { seek(0); play() } else if stream != nil { pause(); seek(0) } else { step(1) }
    }
    @objc func interrupted(_ n:Notification) {
        if n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == AVAudioSession.InterruptionType.began.rawValue {
            resume = playing
            pause()
        } else if resume {
            resume = false
            if AVAudioSession.InterruptionOptions(rawValue:n.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0).contains(.shouldResume) { play() }
        }
    }
    @objc func route(_ n:Notification) {
        if n.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue { pause() }
    }
    func tick() {
        guard let item = player.currentItem else { return }
        if item.status == .failed {
            error = item.error?.localizedDescription ?? "无法解码"
            stop()
            return
        }
        if item.duration.seconds.isFinite { duration = item.duration.seconds }
        let t = player.currentTime().seconds
        guard t.isFinite else { return }
        if playing && player.timeControlStatus == .playing && t > position, let started {
            print("first advancing playback sample ms", -started.timeIntervalSinceNow*1000)
            self.started = nil
            now()
        }
        position = t
        if stream == nil && abs(db.seconds-t) >= 5 { save() }
    }
    func now() {
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: db.current,
            MPMediaItemPropertyPlaybackDuration:duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime:position,
            MPNowPlayingInfoPropertyPlaybackRate:playing ? 1.0 : 0.0]
    }
    func seek(_ value:Double) {
        position = value
        player.seek(to: CMTime(seconds:value, preferredTimescale:600))
        now()
    }
    func play() {
        guard player.currentItem != nil else { return }
        do {
            let audio = AVAudioSession.sharedInstance()
            try audio.setCategory(.playback)
            try audio.setActive(true)
            player.play()
            playing = true
            if stream == nil { db.recent = [db.current] + db.recent.filter { $0 != db.current }.prefix(49) }
            save()
            now()
        } catch { self.error = error.localizedDescription }
    }
    func pause() { player.pause(); playing = false; save(); now() }
    func toggle() { if playing { pause() } else { play() } }
    func stop() {
        pause()
        player.replaceCurrentItem(with:nil)
        stream = nil
        db.current = ""
        position = 0
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        save()
    }
    func step(_ delta:Int) {
        if stream != nil { seek(0); return }
        guard let i = queue.firstIndex(of:db.current) else { return }
        let next = db.mode == 2 ? queue.filter { $0 != db.current }.randomElement() : nil
        select(next ?? queue[(i+delta+queue.count)%queue.count], queue)
    }
    func listen(_ audio:AudioSource) {
        started = Date()
        stream = audio
        queue = []
        db.current = audio.filename
        position = 0
        duration = 0
        art = nil
        lyrics = []
        let item = AVPlayerItem(url:audio.url)
        player.replaceCurrentItem(with:item)
        play()
    }
    func select(_ song:String, _ list:[String], restore:Bool = false) {
        started = Date()
        stream = nil
        queue = list
        let url = file(song)
        db.current = song
        position = restore ? db.seconds : 0
        duration = 0
        art = nil
        lyrics = []
        let asset = AVURLAsset(url:url)
        player.replaceCurrentItem(with:AVPlayerItem(asset:asset))
        if restore { seek(position) } else { play() }
        Task {
            let lines = await Task.detached {
                Line.parse((try? String(contentsOf:url.deletingPathExtension().appendingPathExtension("lrc"), encoding:.utf8)) ?? "")
            }.value
            guard stream == nil, db.current == song else { return }
            lyrics = lines
            if let metadata = try? await asset.load(.commonMetadata),
               let cover = metadata.first(where:{ $0.commonKey == .commonKeyArtwork }),
               let data = try? await cover.load(.dataValue), db.current == song {
                art = UIImage(data:data)
            }
        }
    }
    @Published var playlistRevision = UUID()
    private var scan = UUID()
    func refresh(_ urls:[URL] = []) async {
        do {
            try await Task.detached {
                let fm = FileManager.default
                for url in urls {
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    guard (Deck.formats + ["lrc","m3u","m3u8"]).contains(url.pathExtension.lowercased()) else { continue }
                    let dest = Deck.folder.appendingPathComponent(url.lastPathComponent)
                    if !fm.fileExists(atPath:dest.path) { try fm.copyItem(at:url,to:dest) }
                }
            }.value
            let request = UUID()
            scan = request
            let files = try await Task.detached {
                let fm = FileManager.default
                return try fm.contentsOfDirectory(at:Deck.folder, includingPropertiesForKeys:nil,options:.skipsHiddenFiles)
                    .filter { Deck.formats.contains($0.pathExtension.lowercased()) }.map(\.lastPathComponent).sorted()
            }.value
            guard request == scan else { return }
            playlistRevision = UUID()
            songs = files
            queue = queue.filter(files.contains)
            if stream != nil { return }
            if !files.contains(db.current) { stop() }
            else if player.currentItem == nil { select(db.current,files,restore:true) }
        } catch { self.error = error.localizedDescription }
    }
    func remove(_ song:String) {
        do {
            try FileManager.default.removeItem(at:file(song))
            scan = UUID()
            if song == db.current { stop() }
            queue.removeAll { $0 == song }
            songs.removeAll { $0 == song }
            db.favorites.remove(song)
            db.recent.removeAll { $0 == song }
            for name in Array(db.lists.keys) { db.lists[name]?.removeAll { $0 == song } }
            save()
            Task { await refresh() }
        } catch { self.error = error.localizedDescription }
    }
    struct Release: Codable { let version:String; let notes:String }
    func check() async {
        do {
            let url = URL(string:"https://github.com/ArslanPioneer/MusicDL-Studio/releases/download/ios-channel/ios.json")!
            let (data,response) = try await URLSession.shared.data(from:url)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            update = try JSONDecoder().decode(Release.self,from:data)
        } catch { update = nil }
    }
}
