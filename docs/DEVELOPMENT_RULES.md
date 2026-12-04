# Development rules — VietLineage Mobile

Tài liệu bổ sung cho AGENTS.md, dành cho người và AI. Bắt buộc đọc docs/MOBILE_CODE_RUBRIC.md (15 tiêu chí và quy tắc quản lý text). Không phải danh sách tính năng đã hoàn thành.

## 1. Quy trình feature
- Xác định actor, quyền BE, màn hình, endpoint, request/response, trạng thái lỗi và tiêu chí nghiệm thu.
- Đối chiếu API thật: method, path, query, DTO, enum, nullability, validation, envelope, pagination, mã lỗi, version/conflict. Không suy luận API chỉ từ tên route Web.
- Viết domain model/interface; data repository mapping; application controller; presentation screen/widget; test; cập nhật tài liệu.
- Ưu tiên module nhỏ, thay đổi tối thiểu; không tạo abstraction chỉ để dự đoán nhu cầu tương lai.

## 2. Quy ước thư mục
```text
lib/
  app/                     # router, DI, root
  presentation/<feature>/  # *_screen.dart, *_widget.dart
  application/             # *_controller.dart; tách theo feature khi lớn
  domain/                  # model, repository interface, failure
  data/                    # REST repository, DTO mapping
  api_client/              # transport, refresh, config, errors
  session_store/           # secure storage
  shared_ui/               # theme, reusable UI
test/                      # unit, widget, integration contract tests
docs/                      # contract, decisions, rules
```
Model và repository được tách theo nghiệp vụ; models.dart, repositories.dart và rest_repositories.dart là barrel export, không chứa logic. UI theo presentation/<feature>/screens và widgets. Application có controller theo feature và common/paged_controller.dart. Không tạo đồng thời cấu trúc services/providers/models kiểu repo mẫu bên cạnh 8 package.
Ví dụ feature thành viên: presentation/members/, application/members/member_controller.dart,
domain/models/member.dart, domain/repositories/member_repository.dart, data/repositories/rest_member_repository.dart, test/member_repository_test.dart.
Tên Dart file snake_case, type UpperCamelCase, biến/hàm lowerCamelCase. Dùng const,
final, required, null safety; tránh dynamic ngoài ranh giới JSON; không ép kiểu mù
với payload không tin cậy. Tách UI lớn thành widget có trách nhiệm rõ ràng.

## 3. Session, networking và dữ liệu
- Một ApiClient chung, cấu hình timeout, lỗi tiếng Việt an toàn, không lộ raw response/PII.
- Auth login/refresh/logout khớp AuthController; không phụ thuộc cookie Web.
- Refresh thất bại do token không hợp lệ → hết phiên; lỗi mạng → báo retry, không giả đăng nhập.
- Khi thêm mutation: không tự retry khi timeout, xử lý 409/version, tránh gửi lặp, tải lại kết quả xác nhận.
- Không lưu profile/ảnh/dữ liệu cây nhạy cảm lâu dài nếu chưa có chính sách. Secure storage chỉ giữ session cần thiết; không ghi token vào prefs/plain text.
- Không hiển thị dữ liệu thuộc clan khác; kiểm tra id/quan hệ scope của response. Hủy hoặc bỏ qua request cũ khi rời screen/đổi scope. Kiểm tra mounted sau await trước khi dùng BuildContext/setState.
- Chú ý pagination zero-based, content/last theo contract; không tải toàn bộ cây/dòng họ mặc định.
- Graph phải bảo toàn id, version, nodes, edges, loại quan hệ, date precision, giới hạn và completeness. Không ép cây thành một cha/mẹ/vợ/chồng duy nhất; không suy diễn quan hệ hoặc tự bỏ edge.
- Quyền admin/manager/member và quyền nền tảng dựa trên BE, không cấp quyền qua biến local. Ẩn/disable action khi chưa biết quyền; BE luôn kiểm tra lại.
- Không sửa API BE trong repo Mobile. Nếu thiếu endpoint, mở issue/ghi blocker, không thêm endpoint giả.

## 4. Design system
Dùng lib/shared_ui/theme/app_theme.dart và constants/app_colors.dart; đồng bộ FE src/shared/styles/tokens.css. Màu chủ đạo
Emerald #012D1D, Paper #F5F0E6, Surface #FBF8F1, Heritage Gold #C6922E,
Gold Text #885B25, Heritage Red #741417, Border #D8CEBC, Ink #24231F.
Be Vietnam Pro là font mục tiêu của Web, chưa đóng gói trong base; không giả định đã cài.
Khi thêm font/logo/assets phải có nguồn và quyền sử dụng phù hợp.

- Material 3, SafeArea, hỗ trợ màn hình nhỏ và text scale; không hardcode layout theo một độ phân giải.
- Touch target tối thiểu khoảng 48 dp; label cho icon button, màu chữ tương phản.
- Form validation cả phía client và BE; loading tránh submit trùng; lỗi field và lỗi toàn trang rõ ràng.
- Các danh sách có loading/empty/error/retry/pagination; màn hình ghi dữ liệu cần xác nhận khi thao tác có hậu quả.
- UI tiếng Việt, tránh hiện mã lỗi/enum thô với người dùng. Không hiển thị trạng thái thành công nếu BE chưa xác nhận.

## 5. Chạy và kiểm thử
Làm theo README.md để sinh runner Android/iOS nếu chưa có. Không dùng flutter create --overwrite.
Kiểm tra diff sau khi sinh runner, giữ lib/, test/, rules hiện có, dùng package com.vietlineage.vietlineage_mobile.
Không thay đổi applicationId/bundle ID tùy tiện. Android cần INTERNET permission; cleartext chỉ debug.
Release dùng HTTPS; iOS thực hiện đúng cấu hình signing/Keychain nếu cần, không lưu signing secrets.

Các lệnh kiểm tra:
```sh
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter build apk --debug
```
Khi chạy format, tránh đưa thay đổi không liên quan vào commit; ưu tiên đường dẫn file đã sửa.
Build iOS cần macOS/Xcode. Test API thật với dữ liệu thử nghiệm có quyền, không chạm production.

Test cần có tùy phạm vi:
- Unit: JSON mapping, validation, state transition, pagination.
- API: envelope/401 refresh/retry giới hạn, 403, 409, lỗi mạng, sai scope.
- Widget: loading, empty, lỗi/retry, form, màn hình nhỏ.
- Smoke: login → chọn clan → list cây/sự kiện → logout.
- Regression: hết phiên, đổi clan nhanh, refresh đồng thời, response cũ.

Nếu thiếu SDK hoặc BE, ghi rõ “chưa chạy” cùng lý do. Test giả không chứng minh tích hợp thật.

## 6. Git và teamwork
- Pull/fetch trước khi làm; giữ working tree của người khác. Dùng branch riêng và PR để review.
- Commit prefix feat:, fix:, refactor:, test:, docs:, chore:; nội dung ngắn, đúng phạm vi.
- Không tự push main, merge PR, force-push hay xóa branch. Người dùng/chủ repo quyết định.
- Không đưa build output, cache, .env hoặc credential vào Git; app nên commit pubspec.lock sau khi sinh.
- Khi thay đổi dependency, giải thích lý do, kiểm tra tương thích SDK và cập nhật lockfile.
- Review checklist: đúng scope, đúng contract, auth/permission, UI/error state, test, docs, không có secret.
- Cập nhật memory.md khi code đổi, giữ nội dung ngắn; không ghi thông tin nhạy cảm hay log dài.

## 7. Chuỗi UI và constants
Không hard-code tiêu đề/label/hint/thông báo/tooltip/enum label trong widget. Dùng AppStrings, AppRoutes, AppColors, AppSizes, AppAssets và ApiEndpoints theo docs/MOBILE_CODE_RUBRIC.md. Không đưa dữ liệu người dùng vào constants. Logic phân trang nằm trong application/common/paged_controller.dart; UI render ListView.builder. Danh sách theo clan chỉ tải sau khi xác thực scope, tab mới tải khi được chọn.
