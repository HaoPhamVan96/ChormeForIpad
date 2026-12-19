import SwiftUI

/// Dấu trang và lịch sử
struct LibraryView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case bookmarks = "Dấu trang"
        case history = "Lịch sử"
        var id: String { rawValue }
    }

    @State var mode: Mode
    var open: (URL) -> Void

    @EnvironmentObject var library: Library
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private func matches(_ url: URL, _ title: String) -> Bool {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        return q.isEmpty || title.lowercased().contains(q) || url.absoluteString.lowercased().contains(q)
    }

    private struct DayGroup: Identifiable {
        var day: Date
        var items: [HistoryItem]
        var id: Date { day }
    }

    private var historyGroups: [DayGroup] {
        let cal = Calendar.current
        let items = library.history.filter { matches($0.url, $0.title) }
        let grouped = Dictionary(grouping: items) { cal.startOfDay(for: $0.date) }
        return grouped.keys.sorted(by: >).map { DayGroup(day: $0, items: grouped[$0] ?? []) }
    }

    private func moveBookmarks(from: IndexSet, to: Int) {
        library.moveBookmarks(from: from, to: to)
    }

    var body: some View {
        NavigationStack {
            List {
                if mode == .bookmarks {
                    let items = library.bookmarks.filter { matches($0.url, $0.title) }
                    if items.isEmpty {
                        empty("Chưa có dấu trang", "Bấm ☆ trên thanh địa chỉ để lưu trang.")
                    }
                    ForEach(items) { b in
                        row(url: b.url, title: b.title, trailing: nil)
                    }
                    .onDelete { idx in library.removeBookmarks(Set(idx.map { items[$0].id })) }
                    .onMove(perform: query.isEmpty ? moveBookmarks : nil)
                } else {
                    if library.history.isEmpty {
                        empty("Chưa có lịch sử", "Các trang bạn mở sẽ hiện ở đây.")
                    }
                    ForEach(historyGroups) { group in
                        Section(header: Text(group.day, format: .dateTime.weekday(.wide).day().month(.wide))) {
                            ForEach(group.items) { h in
                                row(url: h.url, title: h.title, trailing: h.date)
                            }
                            .onDelete { idx in library.removeHistory(Set(idx.map { group.items[$0].id })) }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Theme.bg)
            .searchable(text: $query, prompt: "Tìm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Picker("", selection: $mode) {
                        ForEach(Mode.allCases) { m in Text(m.rawValue).tag(m) }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 260)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") { dismiss() }.fontWeight(.semibold)
                }
                ToolbarItem(placement: .cancellationAction) {
                    if mode == .bookmarks {
                        EditButton()
                    } else if !library.history.isEmpty {
                        Button("Xoá hết", role: .destructive) { library.clearHistory() }
                    }
                }
            }
        }
    }

    private func row(url: URL, title: String, trailing: Date?) -> some View {
        Button { open(url) } label: {
            HStack(spacing: 14) {
                SiteAvatar(url: url, size: 30, corner: 8)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 15, weight: .medium)).lineLimit(1).foregroundStyle(Theme.text)
                    Text(url.absoluteString).font(.system(size: 12.5)).lineLimit(1).foregroundStyle(Theme.textDim)
                }
                Spacer()
                if let d = trailing {
                    Text(d, style: .time).font(.system(size: 12.5)).foregroundStyle(Theme.textDim)
                }
            }
            .padding(.vertical, 4)
        }
        .listRowBackground(Theme.surface)
    }

    private func empty(_ title: String, _ detail: String) -> some View {
        VStack(spacing: 8) {
            Text(title).font(.headline)
            Text(detail).font(.subheadline).foregroundStyle(Theme.textDim)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .listRowBackground(Color.clear)
    }
}
