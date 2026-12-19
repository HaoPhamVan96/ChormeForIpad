import SwiftUI

/// Trang chủ của tab mới: ô tìm kiếm, truy cập nhanh, gần đây
struct StartPageView: View {
    @ObservedObject var tab: BrowserTab
    var focusAddress: () -> Void
    var openSheet: (SheetKind) -> Void

    @EnvironmentObject var library: Library
    @EnvironmentObject var updates: UpdateChecker
    @EnvironmentObject var settings: AppSettings

    private let columns = [GridItem(.adaptive(minimum: 96, maximum: 120), spacing: 22)]

    private var recent: [HistoryItem] {
        var seen = Set<String>()
        return library.history.filter { seen.insert($0.url.host ?? $0.url.absoluteString).inserted }.prefix(5).map { $0 }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 34) {
                hero
                    .padding(.top, 56)

                searchButton

                if updates.available, let latest = updates.latest {
                    updateBanner(latest)
                }

                if !library.bookmarks.isEmpty {
                    section("Truy cập nhanh", action: ("Sửa", { openSheet(.bookmarks) })) {
                        LazyVGrid(columns: columns, spacing: 22) {
                            ForEach(library.bookmarks.prefix(12)) { b in
                                Button { tab.load(b.url) } label: {
                                    VStack(spacing: 10) {
                                        SiteTileIcon(url: b.url, size: 64)
                                        Text(b.title)
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundStyle(Theme.text.opacity(0.85))
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(GlassStyle())
                                .contextMenu {
                                    Button(role: .destructive) { library.removeBookmarks([b.id]) } label: {
                                        Label("Xoá khỏi truy cập nhanh", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                }

                if !recent.isEmpty {
                    section("Gần đây", action: ("Lịch sử", { openSheet(.history) })) {
                        VStack(spacing: 0) {
                            ForEach(recent) { h in
                                Button { tab.load(h.url) } label: {
                                    HStack(spacing: 14) {
                                        SiteAvatar(url: h.url, size: 30, corner: 8)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(h.title).font(.system(size: 15, weight: .medium)).lineLimit(1)
                                            Text(URLInput.displayHost(h.url)).font(.system(size: 12.5)).foregroundStyle(Theme.textDim)
                                        }
                                        Spacer()
                                        Text(h.date, style: .relative)
                                            .font(.system(size: 12))
                                            .foregroundStyle(Theme.textDim)
                                    }
                                    .padding(.horizontal, 16)
                                    .frame(height: 58)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(PressableStyle(corner: 0))
                                .foregroundStyle(Theme.text)
                                if h.id != recent.last?.id { Divider().overlay(Theme.stroke).padding(.leading, 60) }
                            }
                        }
                        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.surface))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.stroke))
                    }
                }

                tips
                    .padding(.bottom, 60)
            }
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 32)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(background)
    }

    private var background: some View {
        ZStack {
            Theme.bg
            RadialGradient(colors: [Theme.accent.opacity(0.22), .clear], center: .top, startRadius: 0, endRadius: 560)
            RadialGradient(colors: [Theme.pink.opacity(0.10), .clear], center: .bottomTrailing, startRadius: 0, endRadius: 600)
        }
        .ignoresSafeArea()
    }

    private var hero: some View {
        VStack(spacing: 16) {
            GlideMark(size: 76)
            Text("Glide")
                .font(.system(size: 44, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.text)
            Text("Trình duyệt xem phim cho iPad · tua ±\(settings.seekSeconds) giây chỉ một chạm")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Theme.textDim)
                .multilineTextAlignment(.center)
        }
    }

    private var searchButton: some View {
        Button(action: focusAddress) {
            HStack(spacing: 14) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                Text("Tìm với \(settings.searchEngine.title) hoặc nhập địa chỉ web")
                    .font(.system(size: 17))
                    .foregroundStyle(Theme.textDim)
                Spacer()
            }
            .padding(.horizontal, 22)
            .frame(height: 58)
            .frame(maxWidth: 600)
            .background(Capsule().fill(Theme.surface))
            .overlay(Capsule().stroke(Color.white.opacity(0.10)))
            .shadow(color: .black.opacity(0.35), radius: 20, y: 10)
        }
        .buttonStyle(GlassStyle())
    }

    private func updateBanner(_ latest: String) -> some View {
        Link(destination: updates.releaseURL ?? UpdateChecker.repoURL) {
            HStack(spacing: 14) {
                Image(systemName: "arrow.down.circle.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(Theme.accentGradient)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Có bản mới v\(latest)").font(.headline).foregroundStyle(Theme.text)
                    Text("Bạn đang dùng v\(updates.current). Chạm để xem cách cập nhật.")
                        .font(.subheadline).foregroundStyle(Theme.textDim)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Theme.textDim)
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.accent.opacity(0.12)))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.accent.opacity(0.35)))
        }
    }

    private var tips: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "hand.tap.fill")
                .font(.system(size: 20))
                .foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 6) {
                Text("Mẹo xem phim").font(.system(size: 15, weight: .semibold))
                Text("Bấm nút toàn màn hình của trình phát để vào chế độ xem phim. Chạm 2 lần mép trái / phải để tua ±\(settings.seekSeconds) giây, chụm hai ngón để lấp kín màn hình, vuốt xuống để thoát. Bàn phím rời: ⌥← / ⌥→ tua, ⌥K phát / dừng.")
                    .font(.system(size: 13.5))
                    .foregroundStyle(Theme.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.surface.opacity(0.7)))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.stroke))
    }

    private func section<Content: View>(_ title: String, action: (String, () -> Void)? = nil,
                                        @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(title)
                    .font(.system(size: 13, weight: .bold))
                    .textCase(.uppercase)
                    .tracking(1.2)
                    .foregroundStyle(Theme.textDim)
                Spacer()
                if let action = action {
                    Button(action.0, action: action.1)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                }
            }
            content()
        }
    }
}
