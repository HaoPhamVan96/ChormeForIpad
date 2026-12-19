import SwiftUI

/// Nút biểu tượng trên thanh công cụ
struct IconButton: View {
    let symbol: String
    var enabled = true
    var tint: Color?
    let action: () -> Void

    init(_ symbol: String, enabled: Bool = true, tint: Color? = nil, action: @escaping () -> Void) {
        self.symbol = symbol
        self.enabled = enabled
        self.tint = tint
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(tint ?? (enabled ? Theme.text : Theme.textDim.opacity(0.45)))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .hoverEffect(.highlight)
        .disabled(!enabled)
    }
}

/// Ô chữ cái màu đại diện cho trang (không gửi tên miền đi đâu để lấy favicon)
struct SiteAvatar: View {
    var url: URL?
    var size: CGFloat = 20
    var corner: CGFloat = 6

    private var host: String { URLInput.displayHost(url) }
    private var letter: String {
        guard let c = host.first(where: { $0.isLetter || $0.isNumber }) else { return "G" }
        return String(c).uppercased()
    }

    var body: some View {
        ZStack {
            if url == nil {
                RoundedRectangle(cornerRadius: corner, style: .continuous).fill(Theme.accentGradient)
                Image(systemName: "sparkle").font(.system(size: size * 0.5, weight: .bold)).foregroundStyle(.white)
            } else {
                RoundedRectangle(cornerRadius: corner, style: .continuous).fill(Theme.avatarColor(for: host))
                Text(letter).font(.system(size: size * 0.52, weight: .bold, design: .rounded)).foregroundStyle(.white)
            }
        }
        .frame(width: size, height: size)
    }
}

/// Biểu tượng trang lớn cho ô truy cập nhanh: thử apple-touch-icon của chính trang, không có thì dùng chữ cái
struct SiteTileIcon: View {
    var url: URL
    var size: CGFloat = 64

    private var iconURL: URL? {
        guard let scheme = url.scheme, let host = url.host else { return nil }
        return URL(string: "\(scheme)://\(host)/apple-touch-icon.png")
    }

    var body: some View {
        AsyncImage(url: iconURL) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFill()
                    .frame(width: size, height: size)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: size * 0.26, style: .continuous))
            default:
                SiteAvatar(url: url, size: size, corner: size * 0.26)
            }
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.35), radius: 10, y: 6)
    }
}

/// Vạch tiến trình tải trang
struct ProgressLine: View {
    var progress: Double
    var visible: Bool

    var body: some View {
        GeometryReader { g in
            Capsule()
                .fill(Theme.accentGradient)
                .frame(width: max(0, g.size.width * progress), height: 2.5)
        }
        .frame(height: 2.5)
        .opacity(visible ? 1 : 0)
        .animation(.easeOut(duration: 0.25), value: progress)
        .animation(.easeInOut(duration: 0.3), value: visible)
        .allowsHitTesting(false)
    }
}

/// Logo chữ của app
struct GlideMark: View {
    var size: CGFloat = 72

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0xFF8A3D), Theme.pink],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            Image(systemName: "goforward")
                .font(.system(size: size * 0.56, weight: .bold))
                .foregroundStyle(.white)
            Image(systemName: "play.fill")
                .font(.system(size: size * 0.2, weight: .bold))
                .foregroundStyle(.white)
                .offset(x: size * 0.015)
        }
        .frame(width: size, height: size)
        .shadow(color: Theme.accent.opacity(0.45), radius: size * 0.3, y: size * 0.12)
    }
}
