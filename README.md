# Glide: trình duyệt xem phim cho iPad

[![release](https://github.com/HaoPhamVan96/ChormeForIpad/actions/workflows/release.yml/badge.svg)](https://github.com/HaoPhamVan96/ChormeForIpad/actions/workflows/release.yml)
[![latest](https://img.shields.io/github/v/release/HaoPhamVan96/ChormeForIpad?label=b%E1%BA%A3n%20m%E1%BB%9Bi%20nh%E1%BA%A5t&color=ff6b3d)](https://github.com/HaoPhamVan96/ChormeForIpad/releases/latest)

Trên điện thoại xoay ngang, trình phát video có nút tua ±10 giây rất tiện. Trên iPad thì không có: phải thu nhỏ trình duyệt mới bấm được nút trong trang,
khó bấm và hay dính vuốt đa nhiệm. **Glide** là trình duyệt kiểu Chrome cho iPad, có chế độ xem phim với bộ điều khiển giống trình phát iPhone.

## Cách nhanh nhất: nút Glide cho Safari (miễn phí, không cài app)

Mở **https://haophamvan96.github.io/ChormeForIpad/** trên iPad, bấm **Chép mã Glide**, dán vào một Phím tắt mới
(tác vụ *Chạy JavaScript trên trang web*, bật *Hiển thị trong Bảng chia sẻ*). Trang có hướng dẫn từng bước.
Khi xem phim trong Safari: **Chia sẻ → Glide** là video phủ kín màn hình với nút ⟲10 ▶ ⟳10 to, chạm 2 lần mép để tua.
Mã nằm ở [`docs/glide.js`](docs/glide.js). Video nằm trong khung (iframe) của trang khác thì Glide đưa nút mở thẳng trình phát.

## Bản app đầy đủ (IPA)

Trình duyệt riêng làm được mọi trang, kể cả video trong khung của trang khác, nhưng phải sideload. Trang tải: **https://haophamvan96.github.io/ChormeForIpad/ipa.html**

## Tính năng

| | |
|---|---|
| **Duyệt web như Chrome** | Dải tab trên cùng, thanh địa chỉ gõ link hoặc từ khoá (Google / DuckDuckGo / Bing), gợi ý từ dấu trang + lịch sử, trang chủ truy cập nhanh, nhớ tab khi mở lại app |
| **Chế độ xem phim** | Bấm nút toàn màn hình của bất kỳ trình phát nào trên trang (kể cả video trong iframe) là video phủ kín iPad, ẩn thanh trạng thái + thanh Home |
| **Điều khiển kiểu iPhone** | Hàng giữa ⟲10 ▶ ⟳10, thanh tua dày dễ kéo, thời gian đã xem / còn lại, tốc độ 0.5×–2×, PiP, lấp kín màn hình, khoá chống chạm nhầm |
| **Cử chỉ** | 1 chạm hiện / ẩn · 2 chạm mép trái / phải tua (cộng dồn) · 2 chạm giữa phát / dừng · chụm lấp kín · vuốt xuống thoát |
| **Không vuốt nhầm** | Khi xem phim, vuốt từ mép phải vuốt 2 lần mới mở Trung tâm điều khiển / đa nhiệm |
| **Thanh video nổi** | Chưa vào chế độ xem phim thì có thanh ⟲ ▶ ⟳ nổi góc dưới (kéo để đổi chỗ) |
| **Chặn quảng cáo / popup** | Chặn các mạng quảng cáo hay gặp ở trang phim, chặn cửa sổ tự bật |
| **Bàn phím rời** | ⌘T, ⌘W, ⌘L, ⌘R, ⌘[ ⌘], ⌃Tab · ⌥← ⌥→ tua, ⌥K phát / dừng · trong chế độ xem phim: ← → Space Esc |
| **Tự báo bản mới** | Đọc GitHub Releases, hiện banner trên trang chủ và trong Cài đặt |

## Cài lên iPad

Glide không có trên App Store, cài bằng sideload (file IPA chưa ký, công cụ sẽ ký bằng Apple ID của bạn):

1. **AltStore / SideStore** (khuyên dùng, tự ký lại 7 ngày / lần): thêm nguồn
   `https://haophamvan96.github.io/ChormeForIpad/apps.json`. Bản mới tự hiện trong mục cập nhật.
2. Hoặc tải [`Glide.ipa` bản mới nhất](https://github.com/HaoPhamVan96/ChormeForIpad/releases/latest/download/Glide.ipa) rồi cài bằng Sideloadly / TrollStore.

## Tự build, tự đánh version (CI/CD)

| Workflow | Khi nào chạy | Làm gì |
|---|---|---|
| `ci.yml` | Pull request, push nhánh khác `main` | Build IPA để kiểm tra biên dịch, đính kèm artifact 7 ngày |
| `release.yml` | Push lên `main` (bỏ qua khi chỉ sửa `*.md` hoặc `docs/`) | Tính version → build IPA trên macOS → tạo tag `vX.Y.Z` + Release *latest* (IPA + `apps.json`) |
| `pages.yml` | Sửa `docs/`, hoặc sau mỗi release | Đăng trang hướng dẫn nút Glide, `glide.js`, trang tải IPA và nguồn AltStore lên GitHub Pages |

Version tự tính từ tag `v*` mới nhất và commit message (kiểu Conventional Commits), build number = số lần chạy workflow:

| Commit message | Ví dụ |
|---|---|
| `fix: …`, `chore: …`, chữ thường | `1.4.2 → 1.4.3` |
| `feat: …` hoặc có `[minor]` | `1.4.3 → 1.5.0` |
| `feat!: …`, `BREAKING CHANGE` hoặc `[major]` | `1.5.0 → 2.0.0` |
| có `[skip release]` | không phát hành |

Chưa có tag nào thì bản đầu là `1.0.0`. Muốn ép kiểu tăng: **Actions → release → Run workflow** chọn `patch / minor / major`.

**Bật 1 lần** (để trang tải + nguồn AltStore chạy): repo **Settings → General → Change visibility → Public**, rồi **Settings → Pages → Source: GitHub Actions**.

## Phát triển

Không cần Mac để sửa code: push lên nhánh, CI build trên macOS. Có Mac thì:

```bash
brew install xcodegen
xcodegen generate          # sinh Glide.xcodeproj từ project.yml (không commit file .xcodeproj)
open Glide.xcodeproj
scripts/build-ipa.sh 1.0.0 1   # ra dist/Glide.ipa
```

```
Glide/
  App/        GlideApp (điểm vào), Theme (màu, kiểu nút)
  Models/     BrowserTab (WKWebView + trạng thái), TabStore, Library (dấu trang / lịch sử), AppSettings, UpdateChecker, URLInput
  Web/        VideoBridge (JS tìm <video>, thay nút toàn màn hình, nhận lệnh tua), ContentBlocker, WebViewHost
  Views/      BrowserView, TabStripView, AddressToolbar, StartPageView, CinemaOverlay, VideoPill, SettingsView, LibraryView
scripts/      build-ipa.sh, next-version.sh, altstore-source.py, make_icon.py
docs/         GitHub Pages: index.html (nút Glide cho Safari), glide.js, ipa.html (trang tải app)
```

Cách chế độ xem phim hoạt động: `VideoBridge` chèn một đoạn JS vào mọi frame. Đoạn JS thay `requestFullscreen` / `webkitEnterFullscreen`
bằng tin nhắn gửi về app, đánh dấu thẻ `<video>` (hoặc iframe chứa nó, lan dần lên frame cha) thành `position:fixed` phủ kín khung và ẩn phần còn lại của trang.
App ẩn thanh tab / địa chỉ, cho WKWebView tràn viền, rồi vẽ bộ điều khiển SwiftUI đè lên. Lệnh tua / phát gửi đúng frame chứa video qua `evaluateJavaScript(in: frame)`.
