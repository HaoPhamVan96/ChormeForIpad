import WebKit

/// Chặn các mạng quảng cáo / popup hay gặp trên trang xem phim (WKContentRuleList)
final class ContentBlocker {
    static let shared = ContentBlocker()

    private(set) var ruleList: WKContentRuleList?
    private var applied = false

    static let domains = [
        "doubleclick.net", "googlesyndication.com", "googleadservices.com", "adservice.google.com",
        "adnxs.com", "popads.net", "popcash.net", "propellerads.com", "propellerclick.com",
        "adsterra.com", "adsterratech.com", "exoclick.com", "exosrv.com", "juicyads.com",
        "trafficjunky.net", "onclickads.net", "onclkds.com", "adcash.com", "hilltopads.net",
        "clickadu.com", "mgid.com", "taboola.com", "outbrain.com", "revcontent.com",
        "ad-maven.com", "a-ads.com", "yllix.com", "popmyads.com", "richads.com",
        "galaksion.com", "bidvertiser.com", "adform.net", "criteo.com", "amazon-adsystem.com",
        "moatads.com", "zedo.com", "adskeeper.com", "monetag.com", "highperformanceformat.com",
        "profitablecpmrate.com", "realsrv.com", "tsyndicate.com", "pushwhy.com", "notix.io",
    ]

    static var json: String {
        let rules: [[String: Any]] = domains.map { d in
            let escaped = d.replacingOccurrences(of: ".", with: "\\.")
            return [
                "trigger": ["url-filter": "^[^:]+://+([^:/]+\\.)?" + escaped + "[:/]"],
                "action": ["type": "block"],
            ]
        }
        let data = (try? JSONSerialization.data(withJSONObject: rules)) ?? Data("[]".utf8)
        return String(data: data, encoding: .utf8) ?? "[]"
    }

    func prepare() {
        WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: "glide-ads-v1", encodedContentRuleList: ContentBlocker.json
        ) { [weak self] list, _ in
            DispatchQueue.main.async {
                self?.ruleList = list
                self?.apply(enabled: AppSettings.shared.blockAds)
            }
        }
    }

    func apply(enabled: Bool) {
        guard let list = ruleList else { return }
        let c = VideoBridge.sharedController
        if enabled && !applied {
            c.add(list)
            applied = true
        } else if !enabled && applied {
            c.remove(list)
            applied = false
        }
    }
}
