import SwiftUI
import WebKit

@MainActor final class SitePage:NSObject,ObservableObject,WKNavigationDelegate {
    let site:MusicSite
    let url:URL
    let web:WKWebView
    @Published var failure:String?
    @Published var loading = true
    @Published var host:String
    init(_ site:MusicSite, url:URL) {
        self.site = site
        self.url = url
        host = url.host ?? site.rawValue
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.mediaTypesRequiringUserActionForPlayback = .all
        web = WKWebView(frame:.zero,configuration:config)
        super.init()
        web.navigationDelegate = self
        web.allowsBackForwardNavigationGestures = true
        start()
    }
    func start() {
        failure = nil
        loading = true
        web.load(URLRequest(url:url,timeoutInterval:20))
    }
    func webView(_ webView:WKWebView,didStartProvisionalNavigation navigation:WKNavigation!) {
        loading = true
    }
    func webView(_ webView:WKWebView,didFinish navigation:WKNavigation!) {
        loading = false
        host = webView.url?.host ?? host
    }
    func webView(_ webView:WKWebView,decidePolicyFor navigationResponse:WKNavigationResponse,decisionHandler:@escaping (WKNavigationResponsePolicy)->Void) {
        if navigationResponse.isForMainFrame, let http = navigationResponse.response as? HTTPURLResponse, http.statusCode >= 400 {
            failure = "官网返回 HTTP \(http.statusCode)"
            loading = false
            decisionHandler(.cancel)
        } else { decisionHandler(.allow) }
    }
    func webView(_ webView:WKWebView,didFailProvisionalNavigation navigation:WKNavigation!,withError error:Error) {
        if (error as NSError).code != NSURLErrorCancelled {
            failure = error.localizedDescription
            loading = false
        }
    }
    func webView(_ webView:WKWebView,didFail navigation:WKNavigation!,withError error:Error) {
        self.webView(webView,didFailProvisionalNavigation:navigation,withError:error)
    }
    func webViewWebContentProcessDidTerminate(_ webView:WKWebView) {
        failure = "网页已被系统关闭"
        loading = false
    }
}

struct SiteBrowser:UIViewRepresentable {
    let page:SitePage
    func makeUIView(context:Context) -> WKWebView { page.web }
    func updateUIView(_ uiView:WKWebView,context:Context) {}
}

struct SiteContent:View {
    @ObservedObject var page:SitePage
    var body:some View {
        VStack(spacing:8) {
            HStack {
                Text(page.host).font(.caption).lineLimit(1)
                Spacer()
                if page.loading { ProgressView() }
                Button { page.start() } label: { Image(systemName:"arrow.clockwise") }
                Link("浏览器打开",destination:page.url)
            }.padding(.horizontal)
            if let failure = page.failure {
                ContentUnavailableView("页面加载失败",systemImage:"wifi.exclamationmark",description:Text(failure))
            } else {
                SiteBrowser(page:page).id(page.site)
            }
        }.onDisappear { page.web.pauseAllMediaPlayback(completionHandler:nil) }
    }
}

struct SearchSession:Identifiable {
    let id = UUID()
    let term:String
    let sites:[MusicSite]
}

struct SiteResults:View {
    let session:SearchSession
    @State private var pages = [SitePage]()
    @State private var selected = 0
    @Environment(\.dismiss) private var dismiss
    var body:some View {
        NavigationStack {
            VStack(spacing:12) {
                ScrollView(.horizontal,showsIndicators:false) {
                    HStack {
                        ForEach(pages.indices,id:\.self) { index in
                            Button(pages[index].site.rawValue) {
                                selected = index
                            }.buttonStyle(.borderedProminent)
                                .tint(index == selected ? .green : .gray)
                        }
                    }.padding(.horizontal)
                }
                if pages.indices.contains(selected) {
                    SiteContent(page:pages[selected]).id(selected)
                }
            }.navigationTitle(session.term).navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("完成") { dismiss() } }
        }.onAppear {
            guard pages.isEmpty else { return }
            pages = session.sites.compactMap { site in
                site.search(session.term).map { SitePage(site,url:$0) }
            }
        }.onDisappear {
            for page in pages { page.web.stopLoading(); page.web.pauseAllMediaPlayback(completionHandler:nil) }
        }
    }
}
