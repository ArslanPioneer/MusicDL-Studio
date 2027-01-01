import SwiftUI
import AVKit
import UniformTypeIdentifiers

@main struct StudioApp: App {
    @StateObject var deck = Deck()
    @AppStorage("theme") var theme = 0
    var body: some Scene {
        WindowGroup {
            Root(d:deck)
                .tint(Color(red:0.03, green:0.68, blue:0.42))
                .preferredColorScheme(theme == 0 ? nil : theme == 1 ? .light : .dark)
        }
    }
}
struct OutputPicker: UIViewRepresentable {
    func makeUIView(context:Context) -> AVRoutePickerView { AVRoutePickerView() }
    func updateUIView(_ view:AVRoutePickerView, context:Context) {}
}

struct Root: View {
    @ObservedObject var d:Deck
    @Environment(\.scenePhase) var phase
    @AppStorage("theme") var theme = 0
    @StateObject private var transfers = Transfers()
    @State var importing = false
    @State var expanded = false
    @State var query = ""
    @State var name = ""
    @State var deleting:String?
    @State var page = 0
    @State var drag:Double?
    @State private var session:SearchSession?
    func openSites(_ sites:[MusicSite]) {
        guard MusicSite.qq.search(query) != nil else { return }
        remember()
        session = SearchSession(term:query,sites:sites)
    }
    var body: some View {
        TabView {
            NavigationStack {
                List {
                    Button { importing = true } label: {
                        VStack(alignment:.leading,spacing:18) {
                            Image(systemName:"waveform.circle.fill").font(.largeTitle)
                            Text("MusicDL Studio").font(.title.bold())
                            Label("从文件导入音乐与歌词", systemImage:"plus")
                        }.padding(24).frame(maxWidth:.infinity,alignment:.leading)
                        .foregroundStyle(.white).background(LinearGradient(colors:[Color(red:0.04,green:0.59,blue:0.37),.black],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:24))
                    }.accessibilityIdentifier("importMusic").listRowInsets(EdgeInsets())
                    Section("最近播放") { rows(d.db.recent) }
                }.navigationTitle("首页")
            }.tabItem { Label("首页",systemImage:"house") }
            NavigationStack {
                List {
                    if MusicSite.qq.search(query) != nil {
                        Section {
                            Button { openSites(MusicSite.allCases) } label: {
                                Label("同时搜索五站",systemImage:"magnifyingglass")
                                    .font(.headline).frame(maxWidth:.infinity).padding(.vertical,5)
                            }.buttonStyle(.borderedProminent)
                            Menu {
                                ForEach(MusicSite.allCases) { site in
                                    Button(site.rawValue) { openSites([site]) }
                                }
                            } label: { Label("只搜一个平台",systemImage:"line.3.horizontal.decrease.circle") }
                        } footer: {
                            Text("点击后将关键词发送给所选官网，按标签查看各站页面。试听和下载权限由平台决定。")
                        }
                        Section("本地歌曲") { rows(d.songs.filter { $0.localizedCaseInsensitiveContains(query) }) }
                    }
                    if query.isEmpty && !d.db.history.isEmpty {
                        Section("历史") {
                            ForEach(d.db.history,id:\.self) { q in Button(q) { query = q } }
                            Button("清空历史") { d.db.history = []; d.save() }
                        }
                    }
                    PlaylistSearch(query:query,deck:d,transfers:transfers,importing:$importing)
                }.navigationTitle("搜索")
                    .searchable(text:$query,placement:.navigationBarDrawer(displayMode:.always),prompt:"歌名、歌手或授权音频链接")
                    .onSubmit(of:.search) { remember() }
                    .sheet(item:$session) { SiteResults(session:$0) }
            }.tabItem { Label("搜索",systemImage:"magnifyingglass") }
            NavigationStack {
                List {
                    NavigationLink("收藏歌曲") { List { rows(d.songs.filter(d.db.favorites.contains)) } }
                    Section("歌单") {
                        HStack {
                            TextField("歌单名称",text:$name)
                            Button("创建") { d.db.lists[name] = []; name = ""; d.save() }
                                .disabled(name.isEmpty || d.db.lists[name] != nil)
                        }
                        ForEach(d.db.lists.keys.sorted(),id:\.self) { key in
                            NavigationLink(key) { List { rows(d.db.lists[key] ?? []) }.navigationTitle(key) }
                                .swipeActions { Button("删除",role:.destructive) { d.db.lists[key] = nil; d.save() } }
                        }
                    }
                    Section("我的音乐") { rows(d.songs) }
                }.navigationTitle("音乐库").toolbar { Button("导入") { importing = true } }
            }.tabItem { Label("音乐库",systemImage:"music.note.list") }
            TransfersView(deck:d,model:transfers).tabItem { Label("下载",systemImage:"arrow.down.circle") }
            NavigationStack {
                Form {
                    Picker("外观",selection:$theme) {
                        Text("跟随系统").tag(0)
                        Text("浅色").tag(1)
                        Text("深色").tag(2)
                    }
                    Section("内置组件 · 构建 62") {
                        Text("CPython 3.13 · musicdl 2.14.2（SongInfo、hosts）")
                        Link("© CharlesPikachu · PolyForm Noncommercial",destination:URL(string:"https://polyformproject.org/licenses/noncommercial/1.0.0/")!)
                    }
                    Section("MusicDL Studio · 0.6.0") {
                        if let release = d.update {
                            Text(release.version.compare("0.6.0",options:.numeric) == .orderedDescending ? "新版 " + release.version : "当前已是最新版本")
                            Text(release.notes)
                        } else { Text("iOS 更新清单暂不可用") }
                        Button("检查更新") { Task { await d.check() } }
                        Link("查看发布记录",destination:URL(string:"https://github.com/ArslanPioneer/MusicDL-Studio/releases")!)
                    }
                }.navigationTitle("设置")
            }.tabItem { Label("设置",systemImage:"gearshape") }
        }
        .safeAreaInset(edge:.bottom) {
            if !d.db.current.isEmpty {
                HStack(spacing:20) {
                    cover.frame(width:46,height:46)
                    Button(d.db.current) { expanded = true }.lineLimit(1)
                    Spacer()
                    playButton
                    Button { if d.stream == nil { d.step(1) } else { d.stop() } } label: { Image(systemName:d.stream == nil ? "forward.fill" : "stop.fill") }
                }.padding().background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:22)).padding(.horizontal)
                .gesture(DragGesture().onEnded { if $0.translation.height < -30 { expanded = true } })
            }
        }
        .sheet(isPresented:$expanded) { full.presentationDragIndicator(.visible) }
        .onChange(of:d.db.current) { if d.db.current.isEmpty { expanded = false } }
        .task { await d.refresh(); await d.check() }
        .onChange(of:phase) { if phase == .active { Task { await d.refresh() } } else { d.save() } }
        .fileImporter(isPresented:$importing,allowedContentTypes:[.audio,.data],allowsMultipleSelection:true) { result in
            do { let urls = try result.get(); Task { await d.refresh(urls) } }
            catch { d.error = error.localizedDescription }
        }
        .alert("操作失败",isPresented:Binding(get:{ !d.error.isEmpty },set:{ _ in d.error = "" })) { Button("好") {} } message:{ Text(d.error) }
        .confirmationDialog("删除文件？",isPresented:Binding(get:{ deleting != nil },set:{ _ in deleting = nil }),presenting:deleting) { song in
            Button("删除 " + song,role:.destructive) { d.remove(song) }
        }
    }
    func remember() {
        guard !query.isEmpty, !query.contains("://") else { return }
        d.db.history = [query] + d.db.history.filter { $0 != query }.prefix(19)
        d.save()
    }
    func favorite(_ song:String) -> some View {
        let liked = d.db.favorites.contains(song)
        return Button {
            if liked { d.db.favorites.remove(song) } else { d.db.favorites.insert(song) }
            d.save()
        } label: { Image(systemName:liked ? "heart.fill" : "heart") }
        .sensoryFeedback(.selection,trigger:liked)
    }
    func rows(_ list:[String]) -> some View {
        let valid = list.filter(d.songs.contains)
        return ForEach(valid,id:\.self) { song in
            HStack {
                Button { d.select(song,valid) } label: {
                    Label(song,systemImage:song == d.db.current ? "waveform" : "music.note").lineLimit(2)
                }
                Spacer()
                favorite(song)
                Menu {
                    ShareLink(item:d.file(song))
                    ForEach(d.db.lists.keys.sorted(),id:\.self) { key in
                        let included = d.db.lists[key]?.contains(song) == true
                        Button((included ? "移出 " : "加入 ") + key) {
                            if included { d.db.lists[key]?.removeAll { $0 == song } }
                            else { d.db.lists[key]?.append(song) }
                            d.save()
                        }
                    }
                    Button("删除文件",role:.destructive) { expanded = false; deleting = song }
                } label: { Image(systemName:"ellipsis.circle") }
            }.buttonStyle(.borderless)
        }
    }
    var playButton:some View {
        Button { d.toggle() } label: { Image(systemName:d.playing ? "pause.fill" : "play.fill") }
    }
    var cover:some View {
        ZStack {
            Color.green.opacity(0.18)
            if let art = d.art { Image(uiImage:art).resizable().scaledToFill() }
            else { Image(systemName:"waveform").font(.largeTitle) }
        }.aspectRatio(1,contentMode:.fit).clipShape(RoundedRectangle(cornerRadius:16))
    }
    var synced:some View {
        let active = d.lyrics.last { $0.time <= d.position }?.id
        return ScrollViewReader { proxy in
            ScrollView {
                ForEach(d.lyrics) { line in
                    Button(line.text) { d.seek(line.time) }.font(.title2.bold()).opacity(active == line.id ? 1 : 0.45).id(line.id)
                }
                if d.lyrics.isEmpty { Text("未找到同名 LRC 歌词") }
            }.onChange(of:active,initial:true) {
                withAnimation { proxy.scrollTo(active ?? -1,anchor:.center) }
            }
        }
    }
    var full:some View {
        ScrollView {
            VStack(spacing:22) {
                Picker("播放页面",selection:$page) {
                    Text("封面").tag(0)
                    Text("歌词").tag(1)
                    Text("队列").tag(2)
                }.pickerStyle(.segmented)
                if page == 0 { cover.frame(maxWidth:440) }
                else if page == 1 { synced.frame(height:320) }
                else if let stream = d.stream { Text(stream.filename).frame(height:320) }
                else { List { rows(d.queue) }.frame(height:320) }
                HStack {
                    Text(d.db.current).font(.headline)
                    Spacer()
                    Text(d.file(d.db.current).pathExtension.uppercased()).font(.caption)
                    if let audio = d.stream {
                        Button { transfers.enqueue(audio.url.absoluteString,deck:d) } label: { Image(systemName:"arrow.down.circle") }
                            .disabled(d.songs.contains(audio.filename) || transfers.jobs.contains { !$0.finished && $0.source == audio })
                    } else { favorite(d.db.current) }
                }
                Slider(value:Binding(get:{ drag ?? min(max(d.position,0),max(d.duration,1)) },set:{ drag = $0 }),in:0...max(1,d.duration)) { editing in
                    if !editing, let value = drag { d.seek(value); drag = nil }
                }
                HStack {
                    Button { d.db.mode = (d.db.mode+1)%3; d.save() } label: { Image(systemName:["repeat","repeat.1","shuffle"][d.db.mode]) }
                    Spacer()
                    Button { d.step(-1) } label: { Image(systemName:"backward.fill") }
                    Spacer()
                    playButton.font(.largeTitle)
                    Spacer()
                    Button { if d.stream == nil { d.step(1) } else { d.stop() } } label: { Image(systemName:d.stream == nil ? "forward.fill" : "stop.fill") }
                    Spacer()
                    OutputPicker().frame(width:38,height:38)
                }.font(.title2)
            }.padding(24)
        }.background(LinearGradient(colors:[.green.opacity(0.22),.clear],startPoint:.top,endPoint:.bottom))
    }
}
