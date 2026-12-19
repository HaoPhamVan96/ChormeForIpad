import SwiftUI
import WebKit

struct SettingsView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var library: Library
    @EnvironmentObject var updates: UpdateChecker
    @Environment(\.dismiss) private var dismiss

    @State private var confirmClearData = false
    @State private var cleared = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Bước tua", selection: $settings.seekSeconds) {
                        ForEach(AppSettings.seekOptions, id: \.self) { s in
                            Text("\(s) giây").tag(s)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Theme.surface)
                    Toggle("Chạm 2 lần mép trái / phải để tua", isOn: $settings.doubleTapSeek)
                    Toggle("Nút toàn màn hình của trang mở chế độ xem phim", isOn: $settings.autoCinema)
                    Toggle("Giữ màn hình sáng khi đang phát", isOn: $settings.keepAwake)
                } header: {
                    Label("Xem phim", systemImage: "play.rectangle")
                } footer: {
                    Text("Chế độ xem phim ẩn thanh trạng thái, thanh Home và chặn vuốt nhầm từ mép màn hình (vuốt lần 2 mới mở đa nhiệm).")
                }

                Section {
                    Picker("Công cụ tìm kiếm", selection: $settings.searchEngine) {
                        ForEach(SearchEngine.allCases) { e in Text(e.title).tag(e) }
                    }
                    Toggle("Chặn quảng cáo", isOn: $settings.blockAds)
                    Toggle("Chặn cửa sổ bật lên tự mở", isOn: $settings.blockPopups)
                    Toggle("Mở trang bản máy tính", isOn: $settings.desktopMode)
                } header: {
                    Label("Duyệt web", systemImage: "globe")
                }

                Section {
                    Button("Xoá lịch sử duyệt web") { library.clearHistory() }
                    Button("Xoá cookie và dữ liệu trang", role: .destructive) { confirmClearData = true }
                    if cleared {
                        Label("Đã xoá", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                    }
                } header: {
                    Label("Dữ liệu", systemImage: "externaldrive")
                }

                Section {
                    HStack {
                        Text("Phiên bản")
                        Spacer()
                        Text("\(updates.current) (\(updates.build))").foregroundStyle(Theme.textDim)
                    }
                    if updates.available, let latest = updates.latest {
                        Link(destination: updates.releaseURL ?? UpdateChecker.repoURL) {
                            Label("Tải bản mới v\(latest)", systemImage: "arrow.down.circle.fill")
                                .foregroundStyle(Theme.accent)
                        }
                    } else {
                        Button {
                            updates.check()
                        } label: {
                            HStack {
                                Text(updates.latest == nil ? "Kiểm tra cập nhật" : "Đang dùng bản mới nhất")
                                Spacer()
                                if updates.checking { ProgressView() }
                            }
                        }
                    }
                    Link(destination: UpdateChecker.repoURL) {
                        Label("Mã nguồn trên GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                } header: {
                    Label("Giới thiệu", systemImage: "info.circle")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.bg)
            .navigationTitle("Cài đặt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") { dismiss() }.fontWeight(.semibold)
                }
            }
            .confirmationDialog("Xoá cookie và dữ liệu của mọi trang? Bạn sẽ bị đăng xuất khỏi các trang web.",
                                isPresented: $confirmClearData, titleVisibility: .visible) {
                Button("Xoá", role: .destructive) {
                    WKWebsiteDataStore.default().removeData(
                        ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: .distantPast
                    ) { cleared = true }
                }
            }
        }
    }
}
