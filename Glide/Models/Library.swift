import Foundation

struct HistoryItem: Codable, Identifiable, Hashable {
    var id = UUID()
    var url: URL
    var title: String
    var date: Date
}

struct Bookmark: Codable, Identifiable, Hashable {
    var id = UUID()
    var url: URL
    var title: String
}

struct Suggestion: Identifiable, Hashable {
    enum Kind { case bookmark, history }
    var id: String { kind == .bookmark ? "b:" + url.absoluteString : "h:" + url.absoluteString }
    var url: URL
    var title: String
    var kind: Kind
}

/// Lịch sử + dấu trang, lưu JSON trong Application Support
final class Library: ObservableObject {
    static let shared = Library()
    private static let maxHistory = 1500

    @Published private(set) var history: [HistoryItem] = []
    @Published private(set) var bookmarks: [Bookmark] = []

    private let dir: URL
    private let io = DispatchQueue(label: "glide.library", qos: .utility)

    private init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        dir = base.appendingPathComponent("Glide", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        history = load([HistoryItem].self, "history.json") ?? []
        bookmarks = load([Bookmark].self, "bookmarks.json") ?? Library.defaultBookmarks
    }

    static let defaultBookmarks: [Bookmark] = [
        ("https://www.youtube.com", "YouTube"),
        ("https://www.google.com", "Google"),
        ("https://www.netflix.com", "Netflix"),
        ("https://www.twitch.tv", "Twitch"),
        ("https://vimeo.com", "Vimeo"),
        ("https://vi.wikipedia.org", "Wikipedia"),
    ].compactMap { pair in URL(string: pair.0).map { Bookmark(url: $0, title: pair.1) } }

    // MARK: Lịch sử

    func addVisit(url: URL, title: String) {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return }
        let name = title.isEmpty ? URLInput.displayHost(url) : title
        if let first = history.first, first.url == url {
            history[0].title = name
            history[0].date = Date()
        } else {
            history.insert(HistoryItem(url: url, title: name, date: Date()), at: 0)
            if history.count > Library.maxHistory { history.removeLast(history.count - Library.maxHistory) }
        }
        save(history, "history.json")
    }

    func removeHistory(_ ids: Set<UUID>) {
        history.removeAll { ids.contains($0.id) }
        save(history, "history.json")
    }

    func clearHistory() {
        history = []
        save(history, "history.json")
    }

    // MARK: Dấu trang

    func isBookmarked(_ url: URL?) -> Bool {
        guard let url = url else { return false }
        return bookmarks.contains { $0.url == url }
    }

    func toggleBookmark(url: URL, title: String) {
        if let i = bookmarks.firstIndex(where: { $0.url == url }) {
            bookmarks.remove(at: i)
        } else {
            bookmarks.append(Bookmark(url: url, title: title.isEmpty ? URLInput.displayHost(url) : title))
        }
        save(bookmarks, "bookmarks.json")
    }

    func removeBookmarks(_ ids: Set<UUID>) {
        bookmarks.removeAll { ids.contains($0.id) }
        save(bookmarks, "bookmarks.json")
    }

    func moveBookmarks(from: IndexSet, to: Int) {
        bookmarks.move(fromOffsets: from, toOffset: to)
        save(bookmarks, "bookmarks.json")
    }

    // MARK: Gợi ý khi gõ thanh địa chỉ

    func suggestions(for text: String, limit: Int = 6) -> [Suggestion] {
        let q = text.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return [] }
        var seen = Set<String>()
        var out: [Suggestion] = []
        func match(_ url: URL, _ title: String) -> Bool {
            url.absoluteString.lowercased().contains(q) || title.lowercased().contains(q)
        }
        for b in bookmarks where match(b.url, b.title) {
            if seen.insert(b.url.absoluteString).inserted { out.append(Suggestion(url: b.url, title: b.title, kind: .bookmark)) }
            if out.count >= limit { return out }
        }
        for h in history where match(h.url, h.title) {
            if seen.insert(h.url.absoluteString).inserted { out.append(Suggestion(url: h.url, title: h.title, kind: .history)) }
            if out.count >= limit { return out }
        }
        return out
    }

    // MARK: Lưu / đọc

    private func load<T: Decodable>(_ type: T.Type, _ name: String) -> T? {
        guard let data = try? Data(contentsOf: dir.appendingPathComponent(name)) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private func save<T: Encodable>(_ value: T, _ name: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        let file = dir.appendingPathComponent(name)
        io.async { try? data.write(to: file, options: .atomic) }
    }
}
