import SwiftUI

enum Theme {
    static let bg = Color(hex: 0x0D0E12)
    static let chrome = Color(hex: 0x14161B)
    static let surface = Color(hex: 0x1E2129)
    static let surfaceHi = Color(hex: 0x292D37)
    static let stroke = Color.white.opacity(0.08)
    static let text = Color.white
    static let textDim = Color.white.opacity(0.58)
    static let accent = Color(hex: 0xFF6B3D)
    static let accent2 = Color(hex: 0xFFA43D)
    static let pink = Color(hex: 0xE83A5C)
    static let accentGradient = LinearGradient(colors: [accent2, accent, pink],
                                               startPoint: .leading, endPoint: .trailing)

    /// Màu nền avatar của trang, cố định theo tên miền
    static let avatarColors: [Color] = [
        Color(hex: 0xFF6B3D), Color(hex: 0x3D8BFF), Color(hex: 0x2EC4A0), Color(hex: 0xA66BFF),
        Color(hex: 0xFFB13D), Color(hex: 0xE83A5C), Color(hex: 0x4CC9F0), Color(hex: 0x7BD389),
    ]

    static func avatarColor(for key: String) -> Color {
        let sum = key.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0x7FFFFFFF }
        return avatarColors[sum % avatarColors.count]
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

/// Nút bấm có phản hồi nhấn (thu nhỏ + nền mờ) dùng cho thanh công cụ
struct PressableStyle: ButtonStyle {
    var corner: CGFloat = 10
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .fill(Color.white.opacity(configuration.isPressed ? 0.12 : 0))
            )
            .scaleEffect(configuration.isPressed ? 0.93 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Nút tròn kiểu kính mờ cho trình phát
struct GlassStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.9 : 1)
            .opacity(configuration.isPressed ? 0.75 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

enum TimeText {
    static func format(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let s = Int(seconds.rounded(.down))
        let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%d:%02d", m, sec)
    }
}
