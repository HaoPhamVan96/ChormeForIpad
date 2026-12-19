import Foundation

/// Biến chữ người dùng gõ trên thanh địa chỉ thành URL (trang web hoặc tìm kiếm)
enum URLInput {
    static func url(from raw: String, engine: SearchEngine) -> URL? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let lower = text.lowercased()

        if ["http://", "https://", "about:", "data:", "file://"].contains(where: { lower.hasPrefix($0) }) {
            if let u = URL(string: text) { return u }
            if let enc = text.addingPercentEncoding(withAllowedCharacters: .urlFragmentAllowed),
               let u = URL(string: enc) { return u }
        }

        if !text.contains(" "), let host = hostPart(of: text) {
            let scheme = isLocal(host) ? "http://" : "https://"
            if let u = URL(string: scheme + text), u.host != nil { return u }
        }
        return engine.url(for: text)
    }

    /// Phần tên máy của chuỗi nếu chuỗi trông giống địa chỉ web
    private static func hostPart(of s: String) -> String? {
        let first = s.split(separator: "/", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? s
        let host = (first.split(separator: ":").first.map(String.init) ?? first).lowercased()
        if host == "localhost" { return host }
        let labels = host.split(separator: ".", omittingEmptySubsequences: false)
        guard labels.count >= 2, labels.allSatisfy({ !$0.isEmpty }) else { return nil }
        if labels.count == 4, labels.allSatisfy({ Int($0) != nil }) { return host }
        guard let tld = labels.last, tld.count >= 2, tld.allSatisfy({ $0.isLetter }) else { return nil }
        return host
    }

    private static func isLocal(_ host: String) -> Bool {
        host == "localhost" || host.split(separator: ".").allSatisfy { Int($0) != nil }
    }

    /// Tên miền gọn để hiện trên thanh địa chỉ (bỏ www.)
    static func displayHost(_ url: URL?) -> String {
        guard let url = url else { return "" }
        guard let host = url.host, !host.isEmpty else { return url.absoluteString }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }
}
