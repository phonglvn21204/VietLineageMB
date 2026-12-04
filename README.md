# VietLineage Mobile

Ứng dụng Flutter độc lập cho VietLineage, dùng chung Spring Boot REST API với Web.
Base này tham khảo cách tách feature, Provider và API service của
[mobile_electroshops](https://github.com/bactxse180308/mobile_electroshops),
đồng thời bám 8 package trong [mobile/README.md của FE](https://github.com/dbao3175/VietLineage---FrontEnd/blob/main/mobile/README.md).
Không sao chép nghiệp vụ bán hàng hay thông tin bí mật từ repo mẫu.

## Chạy lần đầu
Cần Flutter stable có Dart >= 3.5, Android Studio/Android SDK; iOS cần macOS + Xcode.
Tại thư mục repo, tạo native runner bằng Flutter SDK (không dùng --overwrite):

```sh
flutter create --no-pub --platforms=android,ios --org com.vietlineage --project-name vietlineage_mobile .
flutter pub get
flutter analyze
flutter test
```

Native runner và lockfile chưa được sinh trong môi trường hiện tại. Kiểm tra git diff sau
khi tạo runner và commit android/, ios/ và pubspec.lock vào repo.
Với Android chạy BE local port 18080, bật USB debugging / emulator:

```sh
adb reverse tcp:18080 tcp:18080
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:18080
```

Android Emulator cũng có thể dùng http://10.0.2.2:18080 (không cần adb reverse).
iOS Simulator có thể dùng http://127.0.0.1:18080; iPhone thật cần IP LAN của máy BE
hoặc HTTPS staging có chứng chỉ hợp lệ. Thêm `<uses-permission android:name="android.permission.INTERNET" />` ngay dưới thẻ manifest trong android/app/src/main/AndroidManifest.xml (để release có mạng). Với HTTP local, đặt `android:usesCleartextTraffic="true"` trong thẻ application của manifest debug Android (không đặt ở main/release); trên iOS ưu tiên HTTPS hoặc cấu hình ATS ngoại lệ riêng cho debug. Release phải dùng HTTPS, không tắt TLS/ATS.
Không thêm /api/v1 vào API_BASE_URL; app tự thêm.

```sh
flutter run --dart-define=API_BASE_URL=https://your-staging-host
```

## Base đã cung cấp
- Theme Material 3 theo token Web; đăng nhập, khôi phục session, đăng xuất.
- Dio, Bearer token, refresh một lần khi GET gặp 401, secure storage.
- Chọn dòng họ, xem danh sách cây gia phả, danh sách sự kiện, hồ sơ tài khoản.
- Pagination, loading, empty, lỗi và retry; router theo session.
- Không giả lập kết quả API, không tự cấp quyền quản trị. BE quyết định quyền truy cập.

## Cấu trúc
```text
lib/
  main.dart
  app/             # DI, router, root widget
  presentation/    # feature/screens, feature/widgets
  application/     # auth, clans, common/paged_controller
  domain/          # models/, repositories/, failure
  data/            # repositories/, mappers/
  api_client/      # config, Dio, refresh, lỗi
  session_store/   # secure token storage
  shared_ui/       # constants/, theme/, utils/, widgets/
test/
docs/
```

Đây là nền tảng, chưa phải mobile hoàn chỉnh. Chưa có graph tương tác, CRUD gia phả,
đăng ký/OTP/Google login, đóng góp, thông báo, website dòng họ hoặc phân quyền UI chi tiết.
Chưa lưu lựa chọn dòng họ qua lần chạy app (chọn lại để tránh dùng context cũ).
Font dùng mặc định hệ điều hành; chưa đóng gói Be Vietnam Pro.
Xem [docs/api-contract.md](docs/api-contract.md) để mở rộng.

## Quy tắc làm việc cho thành viên và AI

Đọc [AGENTS.md](AGENTS.md) trước khi sửa code, [memory.md](memory.md) để nắm trạng thái và [Development rules](docs/DEVELOPMENT_RULES.md) để triển khai đúng kiến trúc. Claude Code, Cursor, Copilot và Gemini có file hướng dẫn riêng trỏ về quy tắc chung; các công cụ khác cần đọc AGENTS.md trực tiếp nếu không tự nhận. Mặc định làm trên branch riêng và cập nhật memory.md sau thay đổi code.

## Tiêu chí chấm code

[15 tiêu chí chấm code và quản lý chuỗi hiển thị](docs/MOBILE_CODE_RUBRIC.md) là checklist bắt buộc cho mọi feature. AppStrings quản lý text; AppRoutes quản lý navigation; AppColors/AppSizes/AppAssets quản lý UI; ApiEndpoints quản lý path. Giữ 8 package, chia file theo feature như repo tham khảo.

## CI

Workflow Flutter checks dùng Flutter 3.29.3 làm mốc SDK kiểm thử, chạy pub get, format check (tạm advisory đến khi format toàn repo), analyze, test, và sinh runner tạm để thử build APK debug nếu thiếu android/. Runner/lockfile sinh trong CI không tự ghi ngược vào Git. Kiểm tra tab Actions trước khi merge. Không coi workflow có sẵn là đã pass.

## Mobile events

See [docs/mobile-events.md](docs/mobile-events.md). Monthly calendar, draft/edit/publish, member and responsible selection, saved/new locations with BE place lookup, external map, reminder rules and in-app inbox are implemented in the feature branch; verify CI and BE integration before release. No Goong embedded tiles or native push notification SDK is configured.

## APK debug với BE test

APK từ CI dùng http://10.0.2.2:18080 (Android Emulator). Khởi động BE test trên máy host cổng 18080, không dùng dữ liệu production. Tải artifact vietlineage-debug-apk trong Actions của commit review, giải nén và chạy adb install -r app-debug.apk. Kiểm tra adb devices trước. Với điện thoại thật, build riêng bằng Flutter và adb reverse tcp:18080 tcp:18080, API_BASE_URL=http://127.0.0.1:18080; hoặc HTTPS staging. Chỉ origin, không thêm /api/v1. Dùng JDK 17. Nếu HTTP debug bị chặn, cấu hình cleartext riêng manifest debug; không thay đổi release. Smoke test owner, member, guest theo docs/mobile-events.md.
