import SwiftUI
import UIKit
import WebKit

struct VideoState: Equatable {
    var hasVideo = false
    var isPlaying = false
    var currentTime: Double = 0
    /// > 0: độ dài; 0: chưa biết; < 0: phát trực tiếp
    var duration: Double = 0
    var rate: Double = 1

    var isLive: Bool { duration < 0 }
}

/// Một tab trình duyệt: giữ WKWebView và trạng thái hiển thị / video của nó
final class BrowserTab: NSObject, ObservableObject, Identifiable {
    let id = UUID()
    let webView: WKWebView
    weak var store: TabStore?

    @Published var title = ""
    @Published var url: URL?
    @Published var progress: Double = 0
    @Published var isLoading = false
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var loadError: String?

    @Published var video = VideoState()
    @Published private(set) var cinema = false
    @Published var fillScreen = false
    @Published var pillHidden = false

    private var pendingURL: URL?
    private var videoFrame: WKFrameInfo?
    private var videoFid: String?
    private var observations: [NSKeyValueObservation] = []

    var isStartPage: Bool { url == nil }

    init(url: URL? = nil, configuration: WKWebViewConfiguration? = nil) {
        webView = WKWebView(frame: .zero, configuration: configuration ?? BrowserTab.makeConfiguration())
        super.init()
        self.url = url
        pendingURL = url

        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsLinkPreview = true
        webView.isOpaque = false
        webView.backgroundColor = UIColor(Theme.bg)
        webView.scrollView.backgroundColor = UIColor(Theme.bg)
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        if #available(iOS 16.4, *) { webView.isInspectable = true }

        TabRegistry.register(webView, self)
        observe()
    }

    static func makeConfiguration() -> WKWebViewConfiguration {
        let c = WKWebViewConfiguration()
        c.userContentController = VideoBridge.sharedController
        c.allowsInlineMediaPlayback = true
        c.allowsPictureInPictureMediaPlayback = true
        c.allowsAirPlayForMediaPlayback = true
        c.mediaTypesRequiringUserActionForPlayback = []
        c.preferences.javaScriptCanOpenWindowsAutomatically = false
        c.websiteDataStore = .default()
        return c
    }

    private func observe() {
        observations = [
            webView.observe(\.title) { [weak self] wv, _ in self?.title = wv.title ?? "" },
            webView.observe(\.url) { [weak self] wv, _ in
                guard let self = self, let u = wv.url else { return }
                self.url = u
                self.store?.persist()
            },
            webView.observe(\.estimatedProgress) { [weak self] wv, _ in self?.progress = wv.estimatedProgress },
            webView.observe(\.isLoading) { [weak self] wv, _ in self?.isLoading = wv.isLoading },
            webView.observe(\.canGoBack) { [weak self] wv, _ in self?.canGoBack = wv.canGoBack },
            webView.observe(\.canGoForward) { [weak self] wv, _ in self?.canGoForward = wv.canGoForward },
        ]
    }

    // MARK: Điều hướng

    /// Tab khôi phục lúc mở app chỉ tải khi được chọn
    func activate() {
        guard let u = pendingURL else { return }
        pendingURL = nil
        load(u)
    }

    func load(_ u: URL) {
        pendingURL = nil
        loadError = nil
        url = u
        webView.load(URLRequest(url: u))
    }

    func goBack() { webView.goBack() }
    func goForward() { webView.goForward() }

    func reload() {
        loadError = nil
        if webView.url == nil, let u = url { load(u) } else { webView.reload() }
    }

    func reloadOrStop() {
        if isLoading { webView.stopLoading() } else { reload() }
    }

    func goHome() {
        setCinema(false)
        webView.stopLoading()
        url = nil
        title = ""
        loadError = nil
        resetVideo()
        store?.persist()
    }

    func prepareForClose() {
        webView.stopLoading()
        webView.pauseAllMediaPlayback(completionHandler: nil)
    }

    // MARK: Video

    func handleBridge(_ body: Any, frame: WKFrameInfo) {
        guard let m = body as? [String: Any], let type = m["type"] as? String else { return }
        let fid = m["fid"] as? String
        switch type {
        case "state":
            let playing = (m["playing"] as? Bool) ?? false
            let muted = (m["muted"] as? Bool) ?? false
            let sameFrame = fid != nil && fid == videoFid
            // Video khác (quảng cáo tắt tiếng...) chỉ giành quyền khi video hiện tại không phát
            guard sameFrame || videoFid == nil || !video.isPlaying || (playing && !muted) else { return }
            videoFid = fid
            videoFrame = frame
            var s = VideoState()
            s.hasVideo = true
            s.isPlaying = playing
            s.currentTime = number(m["t"])
            s.duration = number(m["d"])
            s.rate = max(0.1, number(m["rate"], 1))
            if s != video { video = s }
        case "fullscreen":
            let on = (m["on"] as? Bool) ?? true
            if on {
                videoFid = fid
                videoFrame = frame
                if AppSettings.shared.autoCinema { setCinema(true) }
            } else {
                setCinema(false)
            }
        default:
            break
        }
    }

    private func number(_ v: Any?, _ fallback: Double = 0) -> Double {
        (v as? NSNumber)?.doubleValue ?? fallback
    }

    private func send(_ name: String, _ arg: Double = 0, mainFrame: Bool = false) {
        let js = "window.__glide&&window.__glide.cmd('\(name)',\(arg));void 0"
        if !mainFrame, let f = videoFrame {
            webView.evaluateJavaScript(js, in: f, in: .page) { _ in }
        } else {
            webView.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    func togglePlay() {
        send("toggle")
        video.isPlaying.toggle()
    }

    func seek(by seconds: Double) {
        send("seek", seconds)
        var t = video.currentTime + seconds
        if video.duration > 0 { t = min(t, video.duration) }
        video.currentTime = max(0, t)
    }

    func seek(to seconds: Double) {
        send("seekTo", seconds)
        video.currentTime = max(0, seconds)
    }

    func setRate(_ rate: Double) {
        send("rate", rate)
        video.rate = rate
    }

    func togglePiP() { send("pip") }

    func setFill(_ on: Bool) {
        fillScreen = on
        send("fit", on ? 1 : 0)
    }

    func setCinema(_ on: Bool) {
        guard cinema != on else { return }
        cinema = on
        if on {
            send("cinema", 1)
        } else {
            fillScreen = false
            send("fit", 0)
            send("cinema", 0)
            if videoFrame != nil { send("cinema", 0, mainFrame: true) }
        }
    }

    private func resetVideo() {
        if cinema { cinema = false }
        video = VideoState()
        videoFid = nil
        videoFrame = nil
        fillScreen = false
        pillHidden = false
    }
}

// MARK: - WKNavigationDelegate

extension BrowserTab: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 preferences: WKWebpagePreferences,
                 decisionHandler: @escaping (WKNavigationActionPolicy, WKWebpagePreferences) -> Void) {
        preferences.preferredContentMode = AppSettings.shared.desktopMode ? .desktop : .mobile
        guard let u = navigationAction.request.url, let scheme = u.scheme?.lowercased() else {
            decisionHandler(.allow, preferences)
            return
        }
        if ["http", "https", "about", "data", "blob", "file", "javascript"].contains(scheme) {
            decisionHandler(.allow, preferences)
            return
        }
        // Link sang app khác (App Store, tel:...) chỉ mở khi người dùng tự bấm
        decisionHandler(.cancel, preferences)
        if navigationAction.navigationType == .linkActivated,
           ["tel", "mailto", "sms", "facetime", "maps"].contains(scheme) {
            UIApplication.shared.open(u)
        }
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        loadError = nil
        resetVideo()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if let u = webView.url { Library.shared.addVisit(url: u, title: webView.title ?? "") }
        store?.persist()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        let e = error as NSError
        if e.domain == NSURLErrorDomain && e.code == NSURLErrorCancelled { return }
        if e.domain == "WebKitErrorDomain" && (e.code == 102 || e.code == 204) { return }
        loadError = e.localizedDescription
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }
}

// MARK: - WKUIDelegate

extension BrowserTab: WKUIDelegate {
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        // Link target=_blank do người dùng bấm -> tab mới; popup do script tự mở -> chặn (nếu bật)
        let userTap = navigationAction.navigationType == .linkActivated
        if AppSettings.shared.blockPopups && !userTap { return nil }
        guard let store = store else { return nil }
        let tab = BrowserTab(url: nil, configuration: configuration)
        store.insert(tab, after: self, activate: true)
        return tab.webView
    }

    func webViewDidClose(_ webView: WKWebView) {
        store?.close(self)
    }
}
