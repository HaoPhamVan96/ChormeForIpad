import SwiftUI

/// Thanh điều khiển nổi khi trang đang có video (chưa vào chế độ xem phim).
/// Nằm cách mép màn hình để không dính vuốt đa nhiệm / thanh Home; kéo để đổi chỗ.
struct VideoPill: View {
    @ObservedObject var tab: BrowserTab
    @EnvironmentObject var settings: AppSettings

    @State private var offset: CGSize = .zero
    @State private var dragStart: CGSize = .zero

    private var n: Int { settings.seekSeconds }

    var body: some View {
        HStack(spacing: 2) {
            pillButton("gobackward.\(n)", size: 22) { tab.seek(by: -Double(n)) }
            pillButton(tab.video.isPlaying ? "pause.fill" : "play.fill", size: 24) { tab.togglePlay() }
            pillButton("goforward.\(n)", size: 22) { tab.seek(by: Double(n)) }

            if tab.video.duration > 0 {
                Text("\(TimeText.format(tab.video.currentTime)) / \(TimeText.format(tab.video.duration))")
                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 8)
                    .fixedSize()
            }

            Rectangle().fill(Color.white.opacity(0.15)).frame(width: 1, height: 28).padding(.horizontal, 4)

            pillButton("arrow.up.left.and.arrow.down.right", size: 19, tint: Theme.accent) { tab.setCinema(true) }
            pillButton("xmark", size: 14, tint: .white.opacity(0.6)) { tab.pillHidden = true }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .background(Capsule().fill(Color.black.opacity(0.35)))
        .overlay(Capsule().stroke(Color.white.opacity(0.14)))
        .shadow(color: .black.opacity(0.4), radius: 22, y: 10)
        .offset(offset)
        .gesture(
            DragGesture(minimumDistance: 8)
                .onChanged { v in
                    offset = CGSize(width: dragStart.width + v.translation.width,
                                    height: dragStart.height + v.translation.height)
                }
                .onEnded { _ in dragStart = offset }
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        .padding(.trailing, 28)
        .padding(.bottom, 40)
    }

    private func pillButton(_ symbol: String, size: CGFloat, tint: Color = .white, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 52, height: 52)
                .contentShape(Circle())
        }
        .buttonStyle(GlassStyle())
        .hoverEffect(.highlight)
    }
}
