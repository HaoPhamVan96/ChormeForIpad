import SwiftUI

/// Dải tab phía trên kiểu Chrome trên iPad
struct TabStripView: View {
    @EnvironmentObject var store: TabStore

    var body: some View {
        HStack(spacing: 4) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(store.tabs) { t in
                            TabChip(tab: t, selected: t.id == store.selectedID)
                                .id(t.id)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.top, 6)
                }
                .onChange(of: store.selectedID) { id in
                    guard let id = id else { return }
                    withAnimation(.easeInOut(duration: 0.25)) { proxy.scrollTo(id, anchor: .center) }
                }
            }

            Button {
                store.newTab()
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .frame(width: 44, height: 40)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
            .hoverEffect(.highlight)
            .padding(.trailing, 8)
            .padding(.top, 6)
        }
        .frame(height: 48)
        .background(Theme.chrome)
    }
}

struct TabChip: View {
    @ObservedObject var tab: BrowserTab
    var selected: Bool
    @EnvironmentObject var store: TabStore

    private var title: String {
        if tab.isStartPage { return "Trang chủ" }
        return tab.title.isEmpty ? URLInput.displayHost(tab.url) : tab.title
    }

    var body: some View {
        HStack(spacing: 9) {
            if tab.isLoading {
                ProgressView()
                    .controlSize(.small)
                    .tint(Theme.accent)
                    .frame(width: 18, height: 18)
            } else {
                SiteAvatar(url: tab.url, size: 18, corner: 5)
            }
            Text(title)
                .font(.system(size: 13.5, weight: selected ? .semibold : .medium))
                .foregroundStyle(selected ? Theme.text : Theme.textDim)
                .lineLimit(1)
            Spacer(minLength: 0)
            if tab.video.isPlaying {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.accent)
            }
            Button {
                store.close(tab)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(Theme.textDim)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(Color.white.opacity(selected ? 0.08 : 0)))
                    .contentShape(Circle())
            }
            .buttonStyle(PressableStyle(corner: 12))
        }
        .padding(.leading, 12)
        .padding(.trailing, 6)
        .frame(width: selected ? 236 : 188, height: 42)
        .background(
            UnevenTopRect(radius: 12)
                .fill(selected ? Theme.surface : Color.white.opacity(0.03))
        )
        .overlay(alignment: .top) {
            if selected {
                Capsule().fill(Theme.accentGradient).frame(height: 2.5).padding(.horizontal, 14)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { store.select(tab) }
        .hoverEffect(.highlight)
        .contextMenu {
            Button { store.newTab(url: tab.url) } label: { Label("Nhân bản tab", systemImage: "plus.square.on.square") }
            Button { store.closeOthers(than: tab) } label: { Label("Đóng các tab khác", systemImage: "xmark.square") }
            Button(role: .destructive) { store.close(tab) } label: { Label("Đóng tab", systemImage: "xmark") }
        }
        .animation(.easeInOut(duration: 0.2), value: selected)
    }
}

/// Hình chữ nhật chỉ bo 2 góc trên (iOS 16 chưa có UnevenRoundedRectangle)
struct UnevenTopRect: Shape {
    var radius: CGFloat

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let r = min(radius, rect.height / 2, rect.width / 2)
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        p.addQuadCurve(to: CGPoint(x: rect.minX + r, y: rect.minY), control: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY + r), control: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
