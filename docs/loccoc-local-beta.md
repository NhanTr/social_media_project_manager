# Bản beta cục bộ LocCoc

Tài liệu cho QA của [LC-S5-03](https://trello.com/c/cSf0BUFK) ngày 01/12/2026.
Phạm vi đã chốt là build, smoke test và diễn tập khôi phục cục bộ. Staging
thực tế được bỏ qua theo yêu cầu. Google Play Internal Testing và TestFlight
cần môi trường, định danh ứng dụng và quyền ký phát hành của nhóm.

## Release notes

- Đăng nhập OTP local, chấp nhận Terms, kết bạn, đăng ảnh và xem feed bạn bè.
- Chat/inbox Flutter chạy chế độ demo. Backend có kiểm thử hai người dùng,
  gửi lại tin nhắn, phát thông báo và cập nhật trạng thái đã đọc.
- Quyền Free/Plus, payment sandbox, AI mô phỏng và report/moderation được
  kiểm tra qua Gateway bằng kịch bản tự động.
- OTP hiển thị cục bộ. Push và AI dùng adapter mô phỏng. Checkout dùng
  sandbox HTTPS của bộ kiểm thử, không phát sinh giao dịch thật.

## Chuẩn bị và tạo bản build

Khởi động Gateway và chuẩn bị tài khoản demo theo
[runbook](loccoc-demo-handover.md). Flyway tạo schema khi database trống.
Tạo hai tài khoản qua OTP local. Lấy admin user và mật khẩu từ cấu hình
Compose local của moderation. Giữ JWT, key nội bộ và webhook secret ở
backend. Flutter chỉ nhận `APP_ENV` và địa chỉ Gateway.

```sh
cd loccoc_application
flutter pub get
flutter build apk --debug --dart-define=APP_ENV=dev
flutter build ios --simulator --debug --dart-define=APP_ENV=dev
```

Android APK nằm ở `build/app/outputs/flutter-apk/app-debug.apk`. Cài trên
Android emulator bằng `adb install -r build/app/outputs/flutter-apk/app-debug.apk`.
Job Flutter trên GitHub Actions lưu APK dưới tên `loccoc-android-qa-debug`.
Trên macOS, mở một iOS Simulator rồi chạy
`xcrun simctl install booted build/ios/iphonesimulator/Runner.app`.
Hai lệnh cài dùng cấu hình local. Bản Android hiện dùng định danh
`com.example.loccoc_application` và khóa debug. Bản iOS Simulator dùng
`com.example.loccocApplication`.

## Smoke và rollback

1. Kiểm tra Gateway trả `UP` tại `/actuator/health` và Flyway đã chạy xong.
2. Cài trên emulator/simulator mới. Mở app, đăng nhập, chấp nhận Terms và
   chạy kịch bản hai người dùng theo runbook.
3. Với cùng định danh và khóa debug, cài lại bản mới lên bản cũ để kiểm tra
   nâng cấp. Xác nhận hồ sơ, feed và quyền truy cập sau khi mở app.
4. Diễn tập rollback với dữ liệu thử. Lưu APK và bản Simulator trước đó.
   Quay lại bản build đã lưu trên thiết bị thử. Nếu cần quay lại backend,
   kiểm tra tương thích schema trước và dùng backup đã restore thử.
   Chạy lại health check, đăng nhập và mở feed sau khi quay lại.

Ghi lại commit, phiên bản build, nền tảng, từng bước đạt hoặc bị chặn và
kết quả rollback vào [hồ sơ QA](evidence/2026-12-01-loccoc-s5-local-qa.md).
Bằng chứng phát hành chính thức cần các bản ký
cài được từ Play Console và TestFlight, URL HTTPS và smoke test của staging.
