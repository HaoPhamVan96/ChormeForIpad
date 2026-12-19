import SwiftUI
import WebKit

/// Gắn WKWebView của tab đang chọn vào giao diện SwiftUI (đổi tab = thay subview, không tạo lại trang)
struct WebViewHost: UIViewRepresentable {
    let tab: BrowserTab

    func makeUIView(context: Context) -> WebContainerView {
        let v = WebContainerView()
        v.show(tab.webView)
        return v
    }

    func updateUIView(_ uiView: WebContainerView, context: Context) {
        uiView.show(tab.webView)
    }
}

final class WebContainerView: UIView {
    private weak var current: WKWebView?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(Theme.bg)
        clipsToBounds = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func show(_ webView: WKWebView) {
        guard current !== webView else { return }
        current?.removeFromSuperview()
        webView.removeFromSuperview()
        webView.translatesAutoresizingMaskIntoConstraints = true
        webView.frame = bounds
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(webView)
        current = webView
    }
}
