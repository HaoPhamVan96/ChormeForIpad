import Foundation

/// Hỏi GitHub Releases xem có bản mới không (giống cách repo GitlabMR báo cập nhật)
final class UpdateChecker: ObservableObject {
    static let repo = "HaoPhamVan96/ChormeForIpad"
    static let repoURL = URL(string: "https://github.com/\(repo)")!

    @Published private(set) var latest: String?
    @Published private(set) var releaseURL: URL?
    @Published private(set) var checking = false
    @Published private(set) var lastError: String?

    var current: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.0.0" }
    var build: String { Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0" }

    var available: Bool {
        guard let l = latest else { return false }
        return UpdateChecker.compare(l, current) > 0
    }

    func check() {
        guard !checking else { return }
        checking = true
        lastError = nil
        var req = URLRequest(url: URL(string: "https://api.github.com/repos/\(UpdateChecker.repo)/releases/latest")!)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        req.timeoutInterval = 15
        URLSession.shared.dataTask(with: req) { [weak self] data, _, error in
            var tag: String?
            var page: URL?
            if let data = data, let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                if let t = obj["tag_name"] as? String { tag = t.hasPrefix("v") ? String(t.dropFirst()) : t }
                if let h = obj["html_url"] as? String { page = URL(string: h) }
            }
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.checking = false
                if let tag = tag {
                    self.latest = tag
                    self.releaseURL = page
                } else {
                    self.lastError = error?.localizedDescription ?? "Chưa có bản phát hành"
                }
            }
        }.resume()
    }

    /// So sánh "1.2.10" với "1.2.9": > 0 nếu a mới hơn
    static func compare(_ a: String, _ b: String) -> Int {
        let pa = a.split(separator: ".").map { Int($0) ?? 0 }
        let pb = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(pa.count, pb.count) {
            let x = i < pa.count ? pa[i] : 0
            let y = i < pb.count ? pb[i] : 0
            if x != y { return x > y ? 1 : -1 }
        }
        return 0
    }
}
