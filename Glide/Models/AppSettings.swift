import Foundation
import Combine

enum SearchEngine: String, CaseIterable, Identifiable {
    case google, duckduckgo, bing

    var id: String { rawValue }

    var title: String {
        switch self {
        case .google: return "Google"
        case .duckduckgo: return "DuckDuckGo"
        case .bing: return "Bing"
        }
    }

    func url(for query: String) -> URL? {
        let base: String
        switch self {
        case .google: base = "https://www.google.com/search"
        case .duckduckgo: base = "https://duckduckgo.com/"
        case .bing: base = "https://www.bing.com/search"
        }
        var c = URLComponents(string: base)
        c?.queryItems = [URLQueryItem(name: "q", value: query)]
        return c?.url
    }
}

final class AppSettings: ObservableObject {
    static let shared = AppSettings()
    static let seekOptions = [5, 10, 15, 30]

    private let d = UserDefaults.standard

    @Published var seekSeconds: Int { didSet { d.set(seekSeconds, forKey: "seekSeconds") } }
    @Published var searchEngine: SearchEngine { didSet { d.set(searchEngine.rawValue, forKey: "searchEngine") } }
    @Published var blockPopups: Bool { didSet { d.set(blockPopups, forKey: "blockPopups") } }
    @Published var blockAds: Bool {
        didSet {
            d.set(blockAds, forKey: "blockAds")
            ContentBlocker.shared.apply(enabled: blockAds)
        }
    }
    @Published var desktopMode: Bool { didSet { d.set(desktopMode, forKey: "desktopMode") } }
    @Published var doubleTapSeek: Bool { didSet { d.set(doubleTapSeek, forKey: "doubleTapSeek") } }
    @Published var keepAwake: Bool { didSet { d.set(keepAwake, forKey: "keepAwake") } }
    @Published var autoCinema: Bool { didSet { d.set(autoCinema, forKey: "autoCinema") } }

    private init() {
        d.register(defaults: [
            "seekSeconds": 10, "searchEngine": SearchEngine.google.rawValue,
            "blockPopups": true, "blockAds": true, "desktopMode": true,
            "doubleTapSeek": true, "keepAwake": true, "autoCinema": true,
        ])
        let seek = d.integer(forKey: "seekSeconds")
        seekSeconds = AppSettings.seekOptions.contains(seek) ? seek : 10
        searchEngine = SearchEngine(rawValue: d.string(forKey: "searchEngine") ?? "") ?? .google
        blockPopups = d.bool(forKey: "blockPopups")
        blockAds = d.bool(forKey: "blockAds")
        desktopMode = d.bool(forKey: "desktopMode")
        doubleTapSeek = d.bool(forKey: "doubleTapSeek")
        keepAwake = d.bool(forKey: "keepAwake")
        autoCinema = d.bool(forKey: "autoCinema")
    }
}
