import SwiftUI
import AVFoundation

@main
struct GlideApp: App {
    @StateObject private var settings = AppSettings.shared
    @StateObject private var library = Library.shared
    @StateObject private var tabs = TabStore()
    @StateObject private var updates = UpdateChecker()

    init() {
        // Phát tiếng cả khi gạt im lặng, cho phép PiP / nghe nền
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        ContentBlocker.shared.prepare()
    }

    var body: some Scene {
        WindowGroup {
            BrowserView()
                .environmentObject(settings)
                .environmentObject(library)
                .environmentObject(tabs)
                .environmentObject(updates)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
                .onAppear { updates.check() }
        }
    }
}
