import SwiftUI

enum SheetKind: String, Identifiable {
    case settings, bookmarks, history
    var id: String { rawValue }
}

struct BrowserView: View {
    @EnvironmentObject var store: TabStore

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            if let tab = store.selected {
                TabScene(tab: tab)
            }
        }
    }
}

/// Toàn bộ màn hình của tab đang chọn: dải tab + thanh địa chỉ + trang web + điều khiển video
struct TabScene: View {
    @ObservedObject var tab: BrowserTab
    @EnvironmentObject var store: TabStore
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var library: Library
    @EnvironmentObject var updates: UpdateChecker

    @State private var sheet: SheetKind?
    @State private var addressText = ""
    @FocusState private var addressFocused: Bool

    private var seek: Double { Double(settings.seekSeconds) }

    var body: some View {
        VStack(spacing: 0) {
            if !tab.cinema {
                TabStripView()
                    .transition(.move(edge: .top).combined(with: .opacity))
                AddressToolbar(tab: tab, text: $addressText, focused: $addressFocused, sheet: $sheet)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            content
                .ignoresSafeArea(.container, edges: tab.cinema ? .all : .bottom)
                .ignoresSafeArea(.keyboard)
        }
        .background(Theme.chrome.ignoresSafeArea())
        .statusBarHidden(tab.cinema)
        .persistentSystemOverlays(tab.cinema ? .hidden : .automatic)
        .defersSystemGestures(on: tab.cinema ? .all : [])
        .animation(.spring(response: 0.38, dampingFraction: 0.86), value: tab.cinema)
        .background(shortcuts)
        .sheet(item: $sheet) { kind in
            sheetView(kind)
                .environmentObject(settings)
                .environmentObject(library)
                .environmentObject(store)
                .environmentObject(updates)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
        }
        .onChange(of: tab.video.isPlaying) { playing in
            UIApplication.shared.isIdleTimerDisabled = playing && settings.keepAwake
        }
    }

    // MARK: Nội dung trang

    private var content: some View {
        ZStack {
            Theme.bg
            WebViewHost(tab: tab)
                .opacity(tab.isStartPage ? 0 : 1)

            if tab.isStartPage {
                StartPageView(tab: tab, focusAddress: { addressFocused = true }, openSheet: { sheet = $0 })
                    .transition(.opacity)
            }

            if let err = tab.loadError, !tab.cinema {
                ErrorPage(message: err, url: tab.url, retry: { tab.reload() })
            }

            if addressFocused && !tab.cinema {
                SuggestionList(text: addressText) { url in
                    tab.load(url)
                    addressFocused = false
                }
                .frame(maxHeight: .infinity, alignment: .top)
                .transition(.opacity)
            }

            if tab.cinema {
                CinemaOverlay(tab: tab)
                    .transition(.opacity)
            } else if tab.video.hasVideo && !tab.pillHidden && !tab.isStartPage {
                VideoPill(tab: tab)
                    .transition(.scale(scale: 0.85).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: addressFocused)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: tab.video.hasVideo && !tab.pillHidden)
    }

    @ViewBuilder
    private func sheetView(_ kind: SheetKind) -> some View {
        switch kind {
        case .settings:
            SettingsView()
        case .bookmarks, .history:
            LibraryView(mode: kind == .bookmarks ? .bookmarks : .history) { url in
                tab.load(url)
                sheet = nil
            }
        }
    }

    // MARK: Phím tắt khi dùng bàn phím rời

    private var shortcuts: some View {
        ZStack {
            Button("Tab mới") { store.newTab(); addressFocused = true }
                .keyboardShortcut("t", modifiers: .command)
            Button("Đóng tab") { store.close(tab) }
                .keyboardShortcut("w", modifiers: .command)
            Button("Thanh địa chỉ") { addressFocused = true }
                .keyboardShortcut("l", modifiers: .command)
            Button("Tải lại") { tab.reload() }
                .keyboardShortcut("r", modifiers: .command)
            Button("Quay lại") { tab.goBack() }
                .keyboardShortcut("[", modifiers: .command)
            Button("Đi tiếp") { tab.goForward() }
                .keyboardShortcut("]", modifiers: .command)
            Button("Tab sau") { store.selectNext(1) }
                .keyboardShortcut(.tab, modifiers: .control)
            Button("Tab trước") { store.selectNext(-1) }
                .keyboardShortcut(.tab, modifiers: [.control, .shift])
            Button("Xem phim") { tab.setCinema(!tab.cinema) }
                .keyboardShortcut("f", modifiers: [.command, .shift])
            Button("Lùi \(settings.seekSeconds) giây") { tab.seek(by: -seek) }
                .keyboardShortcut(.leftArrow, modifiers: .option)
            Button("Tới \(settings.seekSeconds) giây") { tab.seek(by: seek) }
                .keyboardShortcut(.rightArrow, modifiers: .option)
            Button("Phát / dừng") { tab.togglePlay() }
                .keyboardShortcut("k", modifiers: .option)
        }
        .opacity(0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Trang báo lỗi tải trang
struct ErrorPage: View {
    var message: String
    var url: URL?
    var retry: () -> Void

    var body: some View {
        ZStack {
            Theme.bg
            VStack(spacing: 18) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 52, weight: .semibold))
                    .foregroundStyle(Theme.accentGradient)
                Text("Không mở được trang")
                    .font(.title2.weight(.bold))
                Text(URLInput.displayHost(url))
                    .font(.headline)
                    .foregroundStyle(Theme.textDim)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textDim)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 440)
                Button(action: retry) {
                    Label("Thử lại", systemImage: "arrow.clockwise")
                        .font(.headline)
                        .padding(.horizontal, 26)
                        .frame(height: 48)
                        .background(Capsule().fill(Theme.accentGradient))
                        .foregroundStyle(.white)
                }
                .buttonStyle(GlassStyle())
                .padding(.top, 6)
            }
            .padding(40)
        }
    }
}
