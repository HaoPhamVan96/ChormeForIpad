import SwiftUI

/// Danh sách tab, lưu lại địa chỉ các tab để mở lại app vẫn còn
final class TabStore: ObservableObject {
    @Published private(set) var tabs: [BrowserTab] = []
    @Published private(set) var selectedID: UUID?

    var selected: BrowserTab? { tabs.first { $0.id == selectedID } }

    init() {
        let d = UserDefaults.standard
        let saved = d.stringArray(forKey: "tabs") ?? []
        for s in saved {
            let t = BrowserTab(url: s.isEmpty ? nil : URL(string: s))
            t.store = self
            tabs.append(t)
        }
        if tabs.isEmpty {
            let t = BrowserTab()
            t.store = self
            tabs.append(t)
        }
        let index = min(max(d.integer(forKey: "selectedTab"), 0), tabs.count - 1)
        select(tabs[index])
    }

    func select(_ tab: BrowserTab) {
        if let cur = selected, cur !== tab { cur.setCinema(false) }
        selectedID = tab.id
        tab.activate()
        persist()
    }

    @discardableResult
    func newTab(url: URL? = nil, activate: Bool = true) -> BrowserTab {
        let t = BrowserTab(url: url)
        t.store = self
        if let cur = selected, let i = tabs.firstIndex(where: { $0 === cur }) {
            tabs.insert(t, at: i + 1)
        } else {
            tabs.append(t)
        }
        if activate { select(t) }
        persist()
        return t
    }

    func insert(_ tab: BrowserTab, after parent: BrowserTab, activate: Bool) {
        tab.store = self
        if let i = tabs.firstIndex(where: { $0 === parent }) {
            tabs.insert(tab, at: i + 1)
        } else {
            tabs.append(tab)
        }
        if activate {
            parent.setCinema(false)
            selectedID = tab.id
        }
        persist()
    }

    func close(_ tab: BrowserTab) {
        guard let i = tabs.firstIndex(where: { $0 === tab }) else { return }
        tab.setCinema(false)
        tab.prepareForClose()
        let wasSelected = tab.id == selectedID
        tabs.remove(at: i)
        if tabs.isEmpty {
            newTab()
            return
        }
        if wasSelected { select(tabs[min(i, tabs.count - 1)]) }
        persist()
    }

    func closeOthers(than keep: BrowserTab) {
        for t in tabs where t !== keep { t.prepareForClose() }
        tabs = [keep]
        select(keep)
    }

    func selectNext(_ step: Int) {
        guard let cur = selected, let i = tabs.firstIndex(where: { $0 === cur }), tabs.count > 1 else { return }
        select(tabs[(i + step + tabs.count) % tabs.count])
    }

    func persist() {
        let d = UserDefaults.standard
        d.set(tabs.map { $0.url?.absoluteString ?? "" }, forKey: "tabs")
        d.set(tabs.firstIndex { $0.id == selectedID } ?? 0, forKey: "selectedTab")
    }
}
