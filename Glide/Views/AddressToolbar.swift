import SwiftUI

/// Thanh công cụ: lùi / tới / tải lại, ô địa chỉ, dấu sao, menu
struct AddressToolbar: View {
    @ObservedObject var tab: BrowserTab
    @Binding var text: String
    var focused: FocusState<Bool>.Binding
    @Binding var sheet: SheetKind?

    @EnvironmentObject var store: TabStore
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var library: Library

    private var isBookmarked: Bool { library.isBookmarked(tab.url) }

    var body: some View {
        HStack(spacing: 4) {
            IconButton("chevron.backward", enabled: tab.canGoBack) { tab.goBack() }
            IconButton("chevron.forward", enabled: tab.canGoForward) { tab.goForward() }
            IconButton(tab.isLoading ? "xmark" : "arrow.clockwise", enabled: !tab.isStartPage) { tab.reloadOrStop() }
            IconButton("house", enabled: !tab.isStartPage) { tab.goHome() }

            addressField
                .padding(.horizontal, 8)

            IconButton(isBookmarked ? "star.fill" : "star",
                       enabled: !tab.isStartPage,
                       tint: isBookmarked ? Theme.accent : nil) {
                if let u = tab.url { library.toggleBookmark(url: u, title: tab.title) }
            }
            if tab.video.hasVideo {
                IconButton("play.rectangle.on.rectangle", tint: Theme.accent) { tab.setCinema(true) }
                    .transition(.scale.combined(with: .opacity))
            }
            menu
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Theme.surface)
        .overlay(alignment: .bottom) {
            ZStack(alignment: .bottom) {
                Rectangle().fill(Theme.stroke).frame(height: 1)
                ProgressLine(progress: tab.progress, visible: tab.isLoading)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: tab.video.hasVideo)
    }

    // MARK: Ô địa chỉ

    private var addressField: some View {
        HStack(spacing: 10) {
            Image(systemName: leadingSymbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(leadingColor)
                .frame(width: 16)

            ZStack(alignment: .leading) {
                TextField("Tìm kiếm hoặc nhập địa chỉ web", text: $text)
                    .focused(focused)
                    .keyboardType(.webSearch)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.go)
                    .font(.system(size: 16))
                    .onSubmit(submit)
                    .opacity(focused.wrappedValue ? 1 : 0)

                if !focused.wrappedValue {
                    Text(tab.isStartPage ? "Tìm kiếm hoặc nhập địa chỉ web" : URLInput.displayHost(tab.url))
                        .font(.system(size: 16, weight: tab.isStartPage ? .regular : .medium))
                        .foregroundStyle(tab.isStartPage ? Theme.textDim : Theme.text)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .contentShape(Rectangle())
                        .onTapGesture { focused.wrappedValue = true }
                }
            }

            if focused.wrappedValue && !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Theme.textDim)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 42)
        .frame(maxWidth: .infinity)
        .background(Capsule().fill(Theme.bg))
        .overlay(
            Capsule().stroke(focused.wrappedValue ? Theme.accent.opacity(0.9) : Theme.stroke,
                             lineWidth: focused.wrappedValue ? 1.5 : 1)
        )
        .animation(.easeInOut(duration: 0.15), value: focused.wrappedValue)
        .onChange(of: focused.wrappedValue) { isFocused in
            guard isFocused else { return }
            text = tab.url?.absoluteString ?? ""
            // Chọn hết chữ để gõ đè luôn như Chrome
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                UIApplication.shared.sendAction(#selector(UIResponder.selectAll(_:)), to: nil, from: nil, for: nil)
            }
        }
    }

    private var leadingSymbol: String {
        if focused.wrappedValue || tab.isStartPage { return "magnifyingglass" }
        return tab.url?.scheme == "https" ? "lock.fill" : "exclamationmark.triangle.fill"
    }

    private var leadingColor: Color {
        if focused.wrappedValue || tab.isStartPage { return Theme.textDim }
        return tab.url?.scheme == "https" ? Theme.textDim : Color(hex: 0xFFB13D)
    }

    private func submit() {
        if let u = URLInput.url(from: text, engine: settings.searchEngine) {
            tab.load(u)
        }
        focused.wrappedValue = false
    }

    // MARK: Menu

    private var menu: some View {
        Menu {
            Button { store.newTab(); focused.wrappedValue = true } label: {
                Label("Tab mới", systemImage: "plus.square.on.square")
            }
            if tab.video.hasVideo {
                Button { tab.setCinema(true) } label: {
                    Label("Chế độ xem phim", systemImage: "play.rectangle.on.rectangle")
                }
            }
            Divider()
            Button { sheet = .bookmarks } label: { Label("Dấu trang", systemImage: "star") }
            Button { sheet = .history } label: { Label("Lịch sử", systemImage: "clock.arrow.circlepath") }
            Divider()
            Button {
                settings.desktopMode.toggle()
                tab.reload()
            } label: {
                Label(settings.desktopMode ? "Xem bản di động" : "Xem bản máy tính",
                      systemImage: settings.desktopMode ? "iphone" : "desktopcomputer")
            }
            if let u = tab.url {
                ShareLink(item: u) { Label("Chia sẻ", systemImage: "square.and.arrow.up") }
                Button { UIPasteboard.general.url = u } label: { Label("Chép địa chỉ", systemImage: "doc.on.doc") }
            }
            Divider()
            Button { sheet = .settings } label: { Label("Cài đặt", systemImage: "gearshape") }
        } label: {
            Image(systemName: "ellipsis.circle")
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(Theme.text)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .hoverEffect(.highlight)
    }
}

/// Gợi ý từ dấu trang + lịch sử khi đang gõ
struct SuggestionList: View {
    var text: String
    var open: (URL) -> Void
    @EnvironmentObject var library: Library

    var body: some View {
        let items = library.suggestions(for: text)
        if !items.isEmpty {
            VStack(spacing: 0) {
                ForEach(items) { s in
                    Button { open(s.url) } label: {
                        HStack(spacing: 14) {
                            Image(systemName: s.kind == .bookmark ? "star.fill" : "clock")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(s.kind == .bookmark ? Theme.accent : Theme.textDim)
                                .frame(width: 20)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.title).font(.system(size: 15, weight: .medium)).lineLimit(1)
                                Text(s.url.absoluteString).font(.system(size: 12.5)).foregroundStyle(Theme.textDim).lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "arrow.up.left").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.textDim)
                        }
                        .padding(.horizontal, 18)
                        .frame(height: 56)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle(corner: 0))
                    if s.id != items.last?.id { Divider().overlay(Theme.stroke).padding(.leading, 52) }
                }
            }
            .foregroundStyle(Theme.text)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.surfaceHi))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.stroke))
            .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
            .frame(maxWidth: 680)
            .padding(.top, 10)
            .padding(.horizontal, 20)
        }
    }
}
