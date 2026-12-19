# CLAUDE.md

Glide: app iPad (SwiftUI + WKWebView, iPadOS 16+) để xem phim trên web với nút tua ±10 giây kiểu trình phát iPhone. Xem README.md.

## Lệnh

- Không build được trên Windows. Kiểm tra biên dịch bằng cách push nhánh (workflow `ci`) hoặc trên Mac: `scripts/build-ipa.sh <version> <build>`.
- Project Xcode sinh từ `project.yml` bằng XcodeGen; không commit `*.xcodeproj`. Thêm file `.swift` vào `Glide/` là đủ.
- Kiểm tra cú pháp JS của `VideoBridge.script`: tách chuỗi giữa `#"""` và `"""#` rồi `new Function(js)` bằng node.
- Icon: `python scripts/make_icon.py Glide/Assets.xcassets/AppIcon.appiconset/icon-1024.png` (rồi chép sang `docs/icon.png`).

## Quy tắc

- Swift 5 mode, deployment target iOS 16: không dùng API iOS 17+ (UnevenRoundedRectangle, onChange 2 tham số, ShapeStyle.opacity...) nếu không bọc `#available`.
- Mọi tab dùng chung `VideoBridge.sharedController`; message handler tra tab qua `TabRegistry` theo `message.webView`. Đừng `add(_:name:)` handler theo từng tab (tab mở bằng window.open dùng chung controller, sẽ crash vì trùng tên).
- Phát hành: push lên `main` = tự ra bản (version theo commit: `feat:` minor, `fix:`/khác patch, `!:`/BREAKING major, `[skip release]` bỏ qua). Không tự tạo tag tay. Chỉ commit / push khi người dùng bảo.
- Giao diện, chữ hiển thị: tiếng Việt có dấu, tông tối, màu nhấn cam `Theme.accent`.
