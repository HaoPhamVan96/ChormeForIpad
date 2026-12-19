import SwiftUI

private struct SeekFlash: Equatable {
    var forward: Bool
    var amount: Int
    var id = UUID()
}

/// Chế độ xem phim: video phủ kín màn hình, bộ điều khiển kiểu trình phát của Chrome / iPhone khi xoay ngang.
/// - Chạm 1 lần: hiện / ẩn điều khiển
/// - Chạm 2 lần mép trái / phải: lùi / tới (cộng dồn khi chạm liên tục), giữa: phát / dừng
/// - Chụm hai ngón: lấp kín / vừa khung · Vuốt xuống: thoát
struct CinemaOverlay: View {
    @ObservedObject var tab: BrowserTab
    @EnvironmentObject var settings: AppSettings

    @State private var visible = true
    @State private var locked = false
    @State private var hideTask: DispatchWorkItem?
    @State private var flash: SeekFlash?
    @State private var flashTask: DispatchWorkItem?
    @State private var scrubTime: Double?

    private var n: Int { settings.seekSeconds }
    private let rates: [Double] = [0.5, 0.75, 1, 1.25, 1.5, 1.75, 2]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Lớp bắt cử chỉ phủ toàn màn hình
                Color.black.opacity(0.001)
                    .contentShape(Rectangle())
                    .gesture(taps(width: geo.size.width))
                    .simultaneousGesture(pinch)
                    .simultaneousGesture(swipeDown)

                if visible && !locked {
                    LinearGradient(stops: [
                        .init(color: .black.opacity(0.6), location: 0),
                        .init(color: .black.opacity(0.15), location: 0.28),
                        .init(color: .black.opacity(0.15), location: 0.62),
                        .init(color: .black.opacity(0.75), location: 1),
                    ], startPoint: .top, endPoint: .bottom)
                    .allowsHitTesting(false)
                    .transition(.opacity)
                }

                if let f = flash {
                    SeekRipple(flash: f, size: geo.size)
                        .allowsHitTesting(false)
                        .transition(.opacity)
                }

                if let t = scrubTime {
                    Text(TimeText.format(t))
                        .font(.system(size: 44, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.5), radius: 10)
                        .allowsHitTesting(false)
                }

                if visible {
                    if locked {
                        lockedControls
                    } else {
                        controls(safe: geo.safeAreaInsets)
                            .transition(.opacity)
                    }
                }
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.22), value: visible)
        .animation(.easeInOut(duration: 0.22), value: locked)
        .onAppear { poke() }
        .onChange(of: tab.video.isPlaying) { playing in
            if playing { poke() } else { show(autoHide: false) }
        }
        .background(cinemaShortcuts)
    }

    // MARK: Bố cục điều khiển

    private func controls(safe: EdgeInsets) -> some View {
        VStack(spacing: 0) {
            // Hàng trên: góc trái (thoát, PiP, lấp kín) — chừa giữa mép trên cho nút đa nhiệm của iPad
            HStack(spacing: 12) {
                glassButton("xmark", size: 17) { tab.setCinema(false) }
                glassButton("pip.enter", size: 17) { tab.togglePiP(); poke() }
                glassButton(tab.fillScreen ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right",
                            size: 16) { tab.setFill(!tab.fillScreen); poke() }
                Text(tab.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(1)
                    .frame(maxWidth: 320, alignment: .leading)
                    .padding(.leading, 4)
                Spacer()
                glassButton("lock.fill", size: 16) { locked = true; poke() }
            }
            .padding(.top, max(safe.top, 20) + 6)
            .padding(.horizontal, max(safe.leading, 24) + 8)

            Spacer()

            // Hàng giữa: ⟲10  ▶  ⟳10 như trình phát iPhone
            HStack(spacing: 0) {
                Spacer()
                centerButton("gobackward.\(n)", size: 40, box: 84) { seek(-1) }
                Spacer().frame(maxWidth: 120)
                centerButton(tab.video.isPlaying ? "pause.fill" : "play.fill", size: 50, box: 108) {
                    tab.togglePlay()
                    poke()
                }
                Spacer().frame(maxWidth: 120)
                centerButton("goforward.\(n)", size: 40, box: 84) { seek(1) }
                Spacer()
            }

            Spacer()

            // Hàng dưới: thanh tua + thời gian + tốc độ
            VStack(spacing: 4) {
                if tab.video.isLive {
                    HStack {
                        Label("TRỰC TIẾP", systemImage: "dot.radiowaves.left.and.right")
                            .font(.system(size: 13, weight: .bold))
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(Capsule().fill(Color.red.opacity(0.85)))
                        Spacer()
                    }
                } else {
                    Scrubber(value: tab.video.currentTime, duration: tab.video.duration,
                             onScrub: { t in scrubTime = t; show(autoHide: false) },
                             onCommit: { t in
                                 scrubTime = nil
                                 tab.seek(to: t)
                                 poke()
                             })
                    HStack {
                        Text(TimeText.format(scrubTime ?? tab.video.currentTime))
                        Spacer()
                        Text("-" + TimeText.format(max(0, tab.video.duration - (scrubTime ?? tab.video.currentTime))))
                    }
                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.8))
                }

                HStack(spacing: 12) {
                    speedMenu
                    if !tab.video.hasVideo {
                        Text("Chưa thấy video trên trang — bấm phát trong trang trước")
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                    Text("Chạm 2 lần mép trái / phải để tua \(n)s")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                }
                .padding(.top, 8)
            }
            .padding(.horizontal, max(safe.leading, 24) + 16)
            .padding(.bottom, max(safe.bottom, 16) + 14)
        }
        .foregroundStyle(.white)
    }

    private var lockedControls: some View {
        VStack {
            HStack {
                Spacer()
                Button {
                    locked = false
                    poke()
                } label: {
                    Label("Mở khoá", systemImage: "lock.open.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .frame(height: 46)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().stroke(Color.white.opacity(0.15)))
                }
                .buttonStyle(GlassStyle())
            }
            Spacer()
        }
        .padding(.top, 34)
        .padding(.trailing, 40)
        .transition(.opacity)
    }

    private var speedMenu: some View {
        Menu {
            ForEach(rates, id: \.self) { r in
                Button {
                    tab.setRate(r)
                    poke()
                } label: {
                    if abs(tab.video.rate - r) < 0.01 {
                        Label(rateText(r), systemImage: "checkmark")
                    } else {
                        Text(rateText(r))
                    }
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "gauge.with.dots.needle.67percent")
                Text(rateText(tab.video.rate))
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .frame(height: 38)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.14)))
        }
    }

    private func rateText(_ r: Double) -> String {
        let s = r == r.rounded() ? String(format: "%.0f", r) : String(format: "%g", r)
        return s + "×"
    }

    private func glassButton(_ symbol: String, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.14)))
                .contentShape(Circle())
        }
        .buttonStyle(GlassStyle())
    }

    private func centerButton(_ symbol: String, size: CGFloat, box: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: box, height: box)
                .background(Circle().fill(Color.black.opacity(0.28)))
                .background(.ultraThinMaterial, in: Circle())
                .contentShape(Circle())
                .shadow(color: .black.opacity(0.35), radius: 12)
        }
        .buttonStyle(GlassStyle())
    }

    // MARK: Cử chỉ

    private func taps(width: CGFloat) -> some Gesture {
        SpatialTapGesture(count: 2)
            .onEnded { v in
                guard !locked else { return }
                let x = v.location.x
                if settings.doubleTapSeek && x < width * 0.38 {
                    seek(-1)
                } else if settings.doubleTapSeek && x > width * 0.62 {
                    seek(1)
                } else {
                    tab.togglePlay()
                    poke()
                }
            }
            .exclusively(before: SpatialTapGesture(count: 1).onEnded { _ in
                if visible { hide() } else { poke() }
            })
    }

    private var pinch: some Gesture {
        MagnificationGesture()
            .onEnded { scale in
                guard !locked else { return }
                if scale > 1.12 && !tab.fillScreen { tab.setFill(true) }
                if scale < 0.9 && tab.fillScreen { tab.setFill(false) }
            }
    }

    private var swipeDown: some Gesture {
        DragGesture(minimumDistance: 40)
            .onEnded { v in
                guard !locked else { return }
                if v.translation.height > 140 && abs(v.translation.width) < v.translation.height * 0.6 {
                    tab.setCinema(false)
                }
            }
    }

    // MARK: Hành động

    private func seek(_ direction: Int) {
        tab.seek(by: Double(direction * n))
        let forward = direction > 0
        withAnimation(.easeOut(duration: 0.15)) {
            if let f = flash, f.forward == forward {
                flash = SeekFlash(forward: forward, amount: f.amount + n)
            } else {
                flash = SeekFlash(forward: forward, amount: n)
            }
        }
        flashTask?.cancel()
        let t = DispatchWorkItem { withAnimation(.easeIn(duration: 0.25)) { flash = nil } }
        flashTask = t
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8, execute: t)
        if visible { poke() }
    }

    private func show(autoHide: Bool) {
        visible = true
        hideTask?.cancel()
        guard autoHide else { return }
        let t = DispatchWorkItem { withAnimation { visible = false } }
        hideTask = t
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5, execute: t)
    }

    private func poke() { show(autoHide: tab.video.isPlaying || locked) }

    private func hide() {
        hideTask?.cancel()
        visible = false
    }

    // Phím tắt trong chế độ xem phim (bàn phím rời)
    private var cinemaShortcuts: some View {
        ZStack {
            Button("Phát / dừng") { tab.togglePlay(); poke() }.keyboardShortcut(.space, modifiers: [])
            Button("Lùi") { seek(-1) }.keyboardShortcut(.leftArrow, modifiers: [])
            Button("Tới") { seek(1) }.keyboardShortcut(.rightArrow, modifiers: [])
            Button("Thoát xem phim") { tab.setCinema(false) }.keyboardShortcut(.escape, modifiers: [])
        }
        .opacity(0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Hiệu ứng gợn bên trái / phải khi tua bằng chạm 2 lần
private struct SeekRipple: View {
    var flash: SeekFlash
    var size: CGSize

    var body: some View {
        ZStack {
            Ellipse()
                .fill(Color.white.opacity(0.12))
                .frame(width: size.width * 0.55, height: size.height * 1.5)
                .offset(x: (flash.forward ? 1 : -1) * size.width * 0.42)
            VStack(spacing: 10) {
                HStack(spacing: -4) {
                    ForEach(0..<3, id: \.self) { _ in
                        Image(systemName: flash.forward ? "arrowtriangle.forward.fill" : "arrowtriangle.backward.fill")
                            .font(.system(size: 20, weight: .bold))
                    }
                }
                Text("\(flash.forward ? "+" : "−")\(flash.amount) giây")
                    .font(.system(size: 17, weight: .bold).monospacedDigit())
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.4), radius: 6)
            .offset(x: (flash.forward ? 1 : -1) * size.width * 0.32)
        }
        .frame(width: size.width, height: size.height)
        .clipped()
        .id(flash.forward)
    }
}

/// Thanh tua dày, dễ kéo bằng ngón tay
struct Scrubber: View {
    var value: Double
    var duration: Double
    var onScrub: (Double) -> Void
    var onCommit: (Double) -> Void

    @State private var dragging: Double?

    var body: some View {
        GeometryReader { g in
            let w = max(g.size.width, 1)
            let shown = dragging ?? value
            let frac = duration > 0 ? min(max(shown / duration, 0), 1) : 0
            let active = dragging != nil
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.25)).frame(height: active ? 10 : 6)
                Capsule().fill(Theme.accentGradient).frame(width: w * frac, height: active ? 10 : 6)
                Circle()
                    .fill(Color.white)
                    .frame(width: active ? 26 : 16, height: active ? 26 : 16)
                    .shadow(color: .black.opacity(0.4), radius: 5)
                    .offset(x: w * frac - (active ? 13 : 8))
            }
            .frame(height: 44)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        guard duration > 0 else { return }
                        let t = min(max(v.location.x / w, 0), 1) * duration
                        dragging = t
                        onScrub(t)
                    }
                    .onEnded { v in
                        guard duration > 0 else { return }
                        let t = min(max(v.location.x / w, 0), 1) * duration
                        dragging = nil
                        onCommit(t)
                    }
            )
            .animation(.easeOut(duration: 0.15), value: active)
        }
        .frame(height: 44)
    }
}
