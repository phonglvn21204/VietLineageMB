# VietLineage Mobile — Quy tắc làm việc chung

Áp dụng cho mọi thành viên và AI (Codex, Claude Code, Cursor, Copilot, Gemini, OpenCode...). Đây là đồ án thật, không phải demo dùng một lần. Quy tắc trong file này áp dụng toàn repo. Nếu yêu cầu mâu thuẫn với kiến trúc hoặc hợp đồng API, báo rõ trước khi thay đổi; không tự ý đổi nghiệp vụ.

## 1. Bắt đầu mỗi phiên
1. Đọc AGENTS.md, memory.md, README.md, docs/MOBILE_CODE_RUBRIC.md và phần liên quan trong docs/DEVELOPMENT_RULES.md.
2. Kiểm tra git status, branch, commit gần nhất. Không ghi đè thay đổi chưa commit của người khác.
3. Nếu làm API, đọc docs/api-contract.md và đối chiếu controller, DTO, security/service của BE cùng repository/schema tương ứng của FE. Ghi rõ ref/commit đã đối chiếu khi cập nhật contract. Không đoán endpoint.
4. Với việc lớn, nêu phạm vi, kế hoạch ngắn, giả định và tiêu chí hoàn thành. Đọc code liên quan trước khi sửa. Nếu thiếu quyền truy cập hoặc môi trường, báo giới hạn, không giả vờ đã kiểm tra.

## 2. Nguồn chuẩn
- Mobile (repo này): https://github.com/phonglvn21204/VietLineageMB
- BE, nguồn chuẩn API, quyền, invariant và dữ liệu: https://github.com/phonglvn21204/VietLineage
- FE Web, tham khảo luồng và UI: https://github.com/dbao3175/VietLineage---FrontEnd
- Tài liệu mobile 8 package: FE Web/mobile/README.md.
- Repo tham khảo cách tổ chức Flutter: https://github.com/bactxse180308/mobile_electroshops (không sao chép nghiệp vụ, secret, cấu hình, hay tài sản chưa rõ giấy phép).

Không tự sửa/push FE Web hoặc BE để xử lý task Mobile. Nếu cần đổi contract, ghi đề xuất và phối hợp với người phụ trách BE/FE.

## 3. Kiến trúc bắt buộc
Giữ Flutter + Dart, Provider/ChangeNotifier, Dio, GoRouter, Flutter Secure Storage. Bám 8 package:
- app: DI, router, bootstrap, auth guard.
- presentation: screen, widget theo feature; nhận state và chuyển sự kiện UI; không gọi Dio trực tiếp.
- application: controller/use case, điều phối nghiệp vụ, session và context dòng họ; phụ thuộc domain (và Flutter foundation cho notifier).
- domain: model thuần Dart, rule, repository interface, failure; không import Flutter/Dio/storage.
- data: REST repository, DTO mapping, kiểm tra scope, pagination; triển khai domain interface.
- api_client: transport Dio, envelope, lỗi HTTP, refresh, retry, config.
- session_store: lưu token an toàn.
- shared_ui: theme/design tokens, widget dùng chung; không chứa logic nghiệp vụ.

Luồng gọi: presentation → application → domain repository interface; data implements interface → api_client → BE. app kết nối dependency. UI chỉ nhận state/controller; không gọi repository trực tiếp trong screen. Ngoại lệ dependency: AppStrings là Dart thuần, cho phép application/data/api_client dùng thông báo tập trung; domain không phụ thuộc shared_ui. Không tạo service locator ngầm, không tạo bộ HTTP client hoặc session riêng cho từng feature. Không đổi framework/kiến trúc hoặc thêm thư viện lớn nếu chưa được thống nhất.

## 4. API và bảo mật
- Dùng API hiện hữu /api/v1, API_BASE_URL chỉ là origin; release bắt buộc HTTPS.
- Bearer token qua ApiClient; lưu access/refresh token bằng secure storage; refresh đồng thời phải dùng chung một tác vụ, retry GET tối đa một lần. Không tự động replay mutation.
- Không log token, mật khẩu, OTP, dữ liệu gia phả nhạy cảm. Không commit .env, keystore, signing key, tài khoản thật hoặc URL chứa credential.
- Backend quyết định quyền; không suy ra quyền từ role name, không bỏ qua 401/403. Không giả lập thành công thanh toán, OAuth, OTP hoặc thao tác ghi.
- Mọi request theo clan/tree/member phải đúng scope. Xóa state/cache cũ khi đổi tài khoản hoặc dòng họ; không để response cũ ghi đè context mới.
- Không lấy mock làm fallback cho API lỗi. Chỉ dùng dữ liệu giả trong test/preview được tách rõ. Tính năng chưa có API ghi “Đang hoàn thiện”.

## 5. UI và code
Giữ nhận diện Web: xanh #012D1D, nền #F5F0E6, surface #FBF8F1, vàng #C6922E, chữ vàng #885B25, đỏ #741417, border #D8CEBC. Theme tập trung. UI tiếng Việt có dấu, ưu tiên màn hình điện thoại, responsive và accessible. Có loading, empty, error, retry, permission state. Không sửa ngoài phạm vi. Bắt buộc AppStrings cho mọi chuỗi UI tĩnh (kể cả lỗi, tooltip, dialog), AppRoutes, AppColors, AppSizes, AppAssets, ApiEndpoints; tách screen/widget theo feature; ListView.builder cho danh sách dài. Review đủ 15 tiêu chí tại docs/MOBILE_CODE_RUBRIC.md.

## 6. Kiểm thử và Git
- Trước khi báo xong: dart format cho file Dart thay đổi; flutter analyze; flutter test; build Android debug nếu native runner/SDK sẵn sàng. Test live với BE test/staging khi cần, không ghi dữ liệu production.
- Fix bug có regression test phù hợp; bổ sung test cho repository/parser/controller/permission/scope và UI mới.
- Branch mới feat/<feature>, fix/<bug>, docs/<topic> hoặc codex/<task>. Commit nhỏ, Conventional Commits. Chỉ commit/push khi người dùng yêu cầu rõ; mặc định không push main, không force-push, không reset --hard, không tự merge PR.
- Sau thay đổi code, cập nhật memory.md: việc hoàn thành, file/contract liên quan, kết quả check thật, phần chưa làm, blocker và bước tiếp theo. Không ghi secret. Chỉ đọc/hỏi đáp thì không cần cập nhật.
- Báo kết quả bằng tiếng Việt: thay đổi, test thực chạy, hạn chế, commit/branch nếu có. Không gọi “done” cho chức năng chưa kiểm thử.

Chi tiết: [Development rules](docs/DEVELOPMENT_RULES.md) | [API contract](docs/api-contract.md) | [Handoff](memory.md).
