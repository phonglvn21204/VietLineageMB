# VietLineage Mobile — Trạng thái và bàn giao

## Cây gia phả theo chi trên Mobile — 2026-12-10

- Nhánh `codex/mobile-branch-tree` từ Mobile `4d1e5d5`, đối chiếu BE `dc75955` và Web `544963d`. Màn cây mặc định tải tổng quan theo chi với `depth=2&maxNodes=100&maxEdges=200`, mở chi khi bấm, thu gọn tại chỗ, tải thêm gốc cây và hậu duệ/phối ngẫu theo cursor. Luồng vào cây từ một thành viên tiếp tục dùng phạm vi người trung tâm.
- Dùng các API `GET /family-trees/{treeId}/branch-graph`, `GET /family-trees/{treeId}/branches/{branchId}/graph` và `GET /family-trees/{treeId}/branch-graph/members/{memberId}/expand`. Kiểm tra tree, branch, member, cursor và phiên bản để tránh gộp dữ liệu lệch phạm vi. Tải lại tổng quan khi xung đột phiên bản. Gỡ dữ liệu của chi thu gọn khỏi sơ đồ ngay cả khi BE trả về qua phía phối ngẫu.
- Flutter 3.29.3 format, analyze sạch và 247/247 test đạt. Android debug assemble thành công với JDK 17. Demo trên Android Emulator với H2 in-memory riêng xác nhận 7 người ở tổng quan, 9 khi mở Chi trưởng, trở về 7 khi thu gọn và 8 khi chỉ mở Chi thứ. Hợp đồng BE đạt 31/31. APK ở `build/app/outputs/flutter-apk/app-debug.apk`, dùng `http://127.0.0.1:18080` qua ADB reverse.
- Chưa chạy trên điện thoại vật lý hay môi trường triển khai. Chưa commit hoặc push. Repo BE giữ nguyên.

## Kiểm thử phiên, giờ Việt Nam và giao dịch — 2026-12-08

- Kiểm thử `fix/web-session-time-transaction-status` từ `a3bb1c5` với Backend `87b7345` và Web `58965eb`. Chuẩn hóa formatter cho `finance_books.dart` bằng Dart 3.7.2 theo CI. Sổ thu chi hiển thị `recordedAt` theo UTC và giữ `occurredAt` theo giờ Việt Nam.
- Dart format theo phạm vi CI đạt 312 tệp. Flutter 3.29.3 analyze sạch và 244/244 test đạt, gồm Google ID token giả lập, QR/Sandbox và lịch sử hoàn tiền. Ba ca parser thời gian đạt trong mỗi lượt với `TZ=UTC`, `Asia/Ho_Chi_Minh`, `America/New_York`. APK debug build thành công trên Flutter 3.41.6 với API kiểm thử cục bộ.
- Chưa nghiệm thu tài khoản Google thật, SePay Sandbox từ ứng dụng hoặc múi giờ trên thiết bị thật. Dữ liệu audit cũ thiếu thông tin về múi giờ của máy ghi cần đối chiếu trước khi diễn giải hàng loạt.

## UTC+7 cho Donation/Event (2026-12-08)

- Nhánh fix/web-session-time-transaction-status từ ff4068c, BE 0d7d742 + nhánh phối hợp. Thêm VietnamTime/DateFormatter cho audit UTC, giờ nghiệp vụ Việt Nam và offset rõ ràng; cập nhật sổ đóng góp, thông báo, lịch sử xác nhận hoàn tiền và hạn QR; không đổi luồng tài chính hay DTO. Hàng lịch sử có nguồn timezone chưa rõ cần đối chiếu.
- Thêm vietnam_time_test.dart. CI diagnostic 47996821700 (Flutter 3.29.3) chạy formatter, analyze sạch, 3/3 test thời gian PASS; áp lại chính xác diff formatter và xóa workflow chẩn đoán tạm. Chưa xác nhận full CI trên commit sau format, build và thiết bị thật. Không merge/deploy.

## Kiểm thử refund recipient confirmation (2026-12-08)

- Nhánh feat/refund-recipient-confirmation (BE d90e542, Web c096804, MB 9317676). Sửa 3 lint `curly_braces_in_flow_control_structures` trong `refund_receipt_controller.dart`/`refund_receipt_panel.dart`, chạy `dart format` 8 file Dart thay đổi. Không đổi contract/API.
- Verify: `dart format --set-exit-if-changed` PASS; `flutter analyze` 11 info deprecation có sẵn, 0 lỗi mới; `flutter test` 241/241 PASS; `flutter build apk --debug` PASS. Chưa chạy live API/emulator với hai tài khoản; `pubspec.lock` và `VietLineage.apk` là thay đổi local, không commit. Không merge/deploy.

## Refund recipient confirmation (2026-12-07)

- Draft branch feat/refund-recipient-confirmation: BE bd3bd0e, Web b7ac242. Add typed receipt state, scoped repository, guard per transfer/version, controller and panel in each recorded refund transfer, notice labels. No donor photo proof yet, no native build/Flutter SDK or live API checks. Do not merge before CI and coordinated verification.


## SePay Sandbox payment (2026-12-07)

- Nhánh feat/sepay-sandbox-payment-simplification, BE cf49ff9: bỏ ô nhập sender trong form dưới QR và dialog; POST chỉ expectedVersion, giữ guard/replay và hoàn tiền. Hiển thị Sandbox, số tiền thử và credit, không trừ tiền thật. CI chẩn đoán 47765287792 trên 084bb6a: Dart format thực tế Flutter 3.29.3, analyze sạch, flutter test test/donations PASS. Đã áp dụng diff formatter chính xác; CI chuẩn/build trên commit cuối chưa xác minh. Không merge main.

## Gói dịch vụ (2026-12-07)

- Nhánh `fix/mobile-full-integration-qa` đồng bộ main `953f72a` sau PR #21. BE `277302f`, Web `b0fe691`. Thêm màn gói dịch vụ theo clan: gói hiệu lực, hạn mức, catalog, lịch sử 20 đơn, mua/gia hạn, hủy đơn/cancel cuối kỳ, thông tin chuyển khoản hoặc VNPay qua allowlist. Giá và trạng thái từ BE, dùng FinancialIntentGuard, không tự ghi nhận PAID. Owner được kiểm tra qua usage, member chỉ xem gói/catalog. Chưa nghiệm thu thanh toán thật. Sửa hai fixture date picker fail từ PR #21, không đổi logic ngày giờ. CI chưa xác nhận.

## Chọn ngày giờ đợt đóng góp (2026-12-06)

- Tiếp tục `fix/mobile-full-integration-qa` từ `d02539a`. Thay hai trường text ngày mở/đóng của CampaignConfigurationForm bằng EventDateField hiện có; lịch + giờ 24h, mặc định giờ Việt Nam, giữ ngày/giờ cũ khi hủy picker, có bỏ chọn. Ngày đóng cần ngày mở và phải sau ngày mở. Giữ contract LocalDateTime `yyyy-MM-ddTHH:mm:ss`, không đổi quyền hay payload, chỉ sửa draft.
- CI SePay trước đó: run 47675632371 analyze sạch, 206 test đạt; CI chuẩn 47675632342 đã qua format/analyze/test, build chưa xác nhận. Đợt ngày giờ: chưa xác nhận CI tại thời điểm ghi. Không sửa BE/Web, không merge main.

## Chuyển khoản SePay ngay tại chi tiết đóng góp (2026-12-06)

- Tiếp tục nhánh `fix/mobile-full-integration-qa` từ main `446665e` sau PR #20. Đối chiếu BE `277302f` (DonationSandboxPaymentController, DonationSandboxPaymentServiceImpl, DTO) và Web `f085f03` (SandboxPaymentForm). Không đổi endpoint: GET/POST /donations/{id}/sandbox-payments; donor-only, enabled + SANDBOX, sender 6–32 chữ số, expectedVersion, idempotency key.
- Đưa form ngay dưới QR ở DonationDetailScreen, tái sử dụng DonationOperationsController ở chế độ paymentOnly (không đọc quyền owner/hoàn tiền), giữ guard hiện có. Không cho gửi thêm khi đã có attempt, không báo thành công trước khi BE đối soát. Có lỗi/retry đọc, hết hạn, kiểm tra lại và làm mới chi tiết; giữ màn hoàn tiền cũ tương thích.
- Kiểm thử/CI và giao dịch Sandbox trên thiết bị thật chưa xác nhận ở commit này. Không sửa BE/Web, không push main.

## Đồng bộ Web/Mobile vòng 2 (2026-12-06)

- Tiếp tục `fix/mobile-full-integration-qa` sau PR #19, base `8eb1514`. Web tham khảo `01a5109`, BE `4261789`. Thu gọn navigation, cải thiện zoom/căn cây và quick sheet, thêm lối tắt đóng góp chọn đợt OPEN có quỹ, phân biệt lỗi Storage và thêm cấu hình chạy mẫu. Chưa xác minh origin thực tế hay provider trên máy người dùng; không nới allowlist, không sửa BE/Web.
- Thông báo: lọc theo clan/type, tìm không dấu, sort, số đếm phần đã tải, mark-read; resolve metadata qua BE. Yêu cầu/phản ánh: ba nhóm, tìm/trạng thái, danh sách queue chỉ khi BE cho phép, đề xuất hồ sơ (tên, quê, tiểu sử) có preview trước/sau và expectedVersion, phản ánh member/relationship từ cây/hồ sơ. Không tự sửa/duyệt hồ sơ, không replay đề xuất khi không rõ kết quả. Các trường và thao tác chỉnh sửa khác vẫn ở Web. CI chẩn đoán #47670700700 trên 7774515: Flutter 3.29.3, analyze không lỗi, 201/201 test đạt sau định dạng. Đã áp dụng lại đúng diff formatter của CI; chờ CI chuẩn xác nhận build. Chưa nghiệm thu thiết bị với BE/Storage thật.

## Rà soát tích hợp 2026-12-06

- Nhánh `fix/mobile-full-integration-qa` từ Mobile `5fd6410`; đối chiếu BE `bf4e967`. Sửa thông báo lỗi đăng ký/OTP/phản ánh, tránh báo gửi OTP chắc chắn khi API chỉ trả chấp nhận, xóa OTP cũ khi gửi lại, kiểm tra avatar URL theo giới hạn 255 và allowlist HTTP debug. Thêm command điều chỉnh dự toán và hạn đóng thu theo BE PR #32; giữ ID dòng cũ, version/idempotency và phân quyền BE.
- Thêm regression tests và xuất LCOV trong CI. Chưa nghiệm thu dịch vụ OTP/Storage/SePay thật, OAuth Google, APK release hoặc E2E trên thiết bị; cần BE test và dữ liệu cô lập. Không sửa Backend/Web, không merge main.
- Android Google login nối SDK 6.2.2 và API xác nhận liên kết bằng mật khẩu khi BE yêu cầu, chỉ bật khi có GOOGLE_CLIENT_ID. Thêm test hồi quy Google, màn phản ánh thật và smoke integration opt-in hai tài khoản trên BE local. Hướng dẫn [mobile-full-integration-qa.md](docs/mobile-full-integration-qa.md).
- Diagnostic run 47664473783 trên b78cb30: analyze sạch, 185 test đạt sau format. Diagnostic run 47665421308 trên 1aaa274: Flutter 3.29.3 analyze sạch, 191/191 test đạt, LCOV artifact 15994860493. Đã áp dụng chính xác formatter từ CI tại f8789db, xóa workflow diagnostic tạm. Strict CI 47665815999 đang chạy tại thời điểm bàn giao; chưa xác nhận debug/release build. Thêm preflight report qua website owner/content member, nút khôi phục xác minh email và OTP. Không dùng dữ liệu thật để nghiệm thu.

Cập nhật lần cuối: 2026-12-06 — phần của Duy (tài khoản, tham gia dòng họ, xem cây gia phả; mobile chỉ xem, tra cứu, tham gia) ghép lên `main` `57a3a6a`, xem tận mắt trên emulator, sửa 4 lỗi giao diện; chia 88 commit trên nhánh `feat/mobile-account-clan-tree` để mở PR vào `main`. Xem mục cuối file. Trước đó: sửa cách tìm banner đăng nhập trong widget test cho PR #15.

- CI dùng Flutter 3.29.3. Widget test tìm banner bằng key của widget để xác minh banner hiện khi mở màn hình và ẩn khi hiện bàn phím. Cả 5 bài kiểm thử màn đăng nhập đạt trên Flutter 3.41.6; hai tệp Dart liên quan đạt kiểm tra định dạng.

## Gom nhánh giao diện Premium (2026-12-06)

- Gom 99 commit của `codex/mobile-premium-ui` tại `021fb26` thành một commit trên `origin/main` tại `9ec579f`. Giữ mã ứng dụng theo nhánh gốc. Cập nhật kiểm thử đăng nhập để tìm đúng ảnh minh họa của thiết kế mới và tiếp tục xác minh hành vi khi hiện bàn phím.
- Flutter 3.41.6 chạy 145/145 test đạt, Dart format đạt cho 39 tệp Dart và build APK debug thành công. Analyzer có sáu thông báo API deprecated và không có lỗi hoặc cảnh báo.

## Cải thiện bốn luồng di sản theo Web (2026-12-05)

- Nhánh `feat/mobile-heritage-web-refinement` từ `a289143`. Đối chiếu Web `f8f73b9` và BE `21889c2`. Chi tiết album chuyển sang lưới ở cỡ chữ thông thường, dùng danh sách khi chữ lớn; ảnh đã tải lướt toàn màn hình, có bộ đếm, nút chuyển và thu phóng. Hộp thư thêm bộ lọc Đã đọc và đếm chưa đọc theo dữ liệu đã tải; chỉ đổi trạng thái sau khi BE xác nhận, giữ các trang đã tải.
- Phản ánh lọc trạng thái tại GET `/reports/me`, hiển thị ngày gửi và nhãn trạng thái, cập nhật danh sách sau khi xem chi tiết. Phục hồi AI có thẻ hạn mức, thanh tiến độ lượt đã dùng/đang giữ và nhãn trạng thái nhất quán. API và đối chiếu nguồn tại [API contract](docs/api-contract.md).
- Flutter 3.29.3 analyze sạch, 143/143 test đạt, format gate 208 file sạch, APK debug build thành công. Trên `emulator-5554`, lướt từ ảnh 1 sang ảnh 2 trên tổng 3 ảnh; lọc thông báo đã đọc và mở đúng chi tiết sự kiện demo; đổi bộ lọc phản ánh và thấy trạng thái trống tương ứng; thấy thẻ hạn mức AI và nút chọn ảnh khi còn 0 lượt. Qua API local, bộ lọc REJECTED của tài khoản đã gửi phản ánh trả một mục có kết luận.
- Backend local vẫn trả 503 cho demo album công khai và dòng họ demo có 0 lượt AI. Phần khách đã được kiểm tra bằng widget test; chưa xác minh đầu cuối album khách và ảnh kết quả AI với cấu hình local hiện tại.

## Tạo album và thêm ảnh trên Mobile (2026-12-05)

- Nhánh `feat/mobile-album-management` từ `dcef181`. Form tạo album cho nhập tên và mô tả tùy chọn, xử lý tên trùng/403 và tải lại danh sách sau khi BE xác nhận. Form thêm ảnh chọn JPG/PNG/WebP từ máy, xem trước, nhập chú thích, tải lên kho theo URL ký sẵn rồi đăng ký ảnh vào đúng album. Số ảnh làm mới khi quay lại danh sách.
- Đối chiếu BE `21889c2` và Web `f8f73b9`, xem [API contract](docs/api-contract.md). Backend quyết định quyền tạo album và quyền thêm ảnh. Tài khoản demo chỉ có quyền đọc nhận 403 khi thử tạo album.
- Flutter 3.29.3 analyze sạch, 141/141 test đạt, format và diff check đạt, APK debug build thành công. Đã cài trên `emulator-5554`, chọn ảnh demo trong trình chọn Android và thêm vào Album Nháp (2 → 3 ảnh). Đọc lại ảnh đã thêm từ MinIO trả 200. Tạo Mobile Album Demo và xác nhận album mới có 0 ảnh qua giao diện và API local.

## Sửa kiểm tra định dạng CI (2026-12-05)

- Trên `feat/mobile-heritage-review`, run của commit `6e7d819` dừng ở định dạng `lib/app/app.dart`. Đã định dạng lại bằng Dart đi kèm Flutter 3.29.3. Lệnh format của workflow kiểm tra 202 file, 0 thay đổi. Dart analyze sạch, 137/137 test đạt và APK debug build thành công. Bản sửa đang ở local, chưa chạy trên GitHub Actions.

## Ghép thay đổi sau khi cập nhật main (2026-12-05)

- Nhánh `feat/mobile-heritage-completion` đã cập nhật tới `45a8f4a`. Giải quyết năm xung đột khi áp stash. Giữ query và kiểm tra khóa idempotency của API tài chính, các thao tác phục hồi ảnh thật, ảnh minh họa từ main, cùng tài liệu tích hợp của cả hai phía. Bản stash vẫn còn. Hai file cấu hình tooling được giữ ở working tree ngoài commit tính năng.
- Kiểm tra bản ghép: Dart format và git diff check đạt, Flutter analyze sạch, 137/137 test đạt. Gradle build APK Android debug thành công. Chưa kiểm tra tích hợp trực tiếp trên máy ảo sau khi ghép.

## Chọn ảnh phục hồi khi hết lượt (2026-12-05)

- Mobile cho mở màn chọn và xem trước JPG/PNG dù dòng họ còn 0 lượt, theo hành vi Web `f8f73b9`. Thao tác tải lên và gửi yêu cầu vẫn cần lượt. Sửa `photo_restoration_screen.dart`, chuỗi UI và kiểm thử widget cho trạng thái 0 lượt. Flutter analyze sạch, 84/84 test đạt và APK Android debug build thành công. Đã cài APK và mở trình chọn ảnh Android trên `emulator-5554` từ màn Phục hồi ảnh AI khi còn 0 lượt.

## Đồng bộ phục hồi ảnh AI với Web (2026-12-05)

- Nhánh `feat/mobile-heritage-completion`. Đối chiếu Web `f8f73b9` và BE `21889c2`. Mobile hiển thị hạn mức, số lượt đã dùng, đang giữ và còn lại; lọc lịch sử theo trạng thái; tự làm mới chi tiết khi yêu cầu đang xử lý. Hủy yêu cầu đang chờ bằng `expectedVersion`, sau xác nhận.
- Bổ sung kiểm tra ảnh JPG/PNG trước khi tải (10 MB, 20 megapixel), kiểm tra lại vé tải hiện có và xác minh lại khi BE báo PENDING. Xem ảnh gốc và kết quả bằng URL ký sẵn, đối chiếu bằng thanh kéo, lưu từng ảnh qua trình chọn tài liệu Android. Hợp đồng tại [API contract](docs/api-contract.md).
- Dart format, `git diff --check`, Flutter 3.29.3 analyze và 84/84 test đã đạt. APK debug build thành công, cài đè trên `emulator-5554` và mở được màn Phục hồi ảnh AI. Backend local xác nhận lọc PENDING và hạn mức 0. Dùng ảnh demo của repo, PUT lên MinIO trả 200 và API xác minh chuyển PENDING → VERIFIED.
- Chưa chạy tác vụ AI đến ảnh kết quả trên backend local vì dòng họ demo có 0 lượt. Cần cấp lượt cho dữ liệu test và có cấu hình nhận yêu cầu/worker/provider để kiểm tra hủy thực tế, đối chiếu và lưu ảnh sinh ra. Lưu ảnh bằng trình chọn tệp đã triển khai trên Android.

## Xác minh bốn luồng với BE Compose local (2026-12-05)

- Nhánh `feat/mobile-heritage-completion`. Đối chiếu BE `21889c2` và FE Web `f8f73b9`. API local ở cổng 18080 báo UP. Dùng tài khoản và dữ liệu demo; tạo một phản ánh và một sự kiện thử nghiệm trên BE local.
- Thư viện thành viên đọc được danh sách, chi tiết và hai ảnh có URL ký sẵn từ MinIO cổng 19000. Album khách trả 503 `WEBSITE_SHARING_UNAVAILABLE`. Mobile hiển thị lý do bằng tiếng Việt qua `ApiError` và có kiểm thử hồi quy. Chưa xác minh thao tác thêm ảnh từ thiết bị.
- Thông báo IN_APP được worker phát cho sự kiện thử. Thành viên mở được sự kiện, đánh dấu đã đọc (204) và inbox trả trạng thái READ. Phản ánh được gửi và thành viên đọc được chi tiết sau khi người có quyền kết luận (REJECTED, NO_VIOLATION).
- Phục hồi AI đọc được lịch sử và lượt của chủ dòng họ (0 lượt); tài khoản thành viên nhận 403 theo quyền. Để xác minh upload, xử lý và ảnh kết quả cần tài khoản demo có lượt, cùng cấu hình nhận yêu cầu, worker và provider. Để thử album khách cần bật chia sẻ công khai và chọn album trên website demo.
- Dart format và `git diff --check` đạt. Flutter 3.29.3 analyze sạch, 81/81 test đạt. Build debug thành công với API `http://127.0.0.1:18080` và kho `http://localhost:19000`. Chưa có thiết bị adb kết nối để kiểm tra trực tiếp. Cấu hình chạy Android xem [API contract](docs/api-contract.md).

## Kiểm tra kết nối BE local (2026-12-05)

- Trên nhánh `feat/mobile-heritage-completion`, kiểm tra source BE `21889c2` và API đang phản hồi ở cổng 8080. Swagger trả 200, các yêu cầu album thành viên, thông báo, phản ánh và lượt AI thiếu Bearer trả 401. Health trả 503 DOWN và album khách trả 503 WEBSITE_SHARING_UNAVAILABLE.
- `ApiConfig` và `RestMemberToolsRepository` hỗ trợ URL ảnh MinIO HTTP trên origin loopback được khai báo cho bản debug. Release vẫn yêu cầu HTTPS khi truyền tải qua URL ký sẵn. Đã bổ sung cấu hình Android ở [API contract](docs/api-contract.md).
- Flutter 3.29.3 analyze sạch, 80/80 test đạt và APK debug build thành công với API 18080, kho MinIO 19000. Probe Dart kiểm tra kho local được khai báo, kho chưa khai báo và địa chỉ HTTP ngoài loopback.
- Chưa xác minh đầu cuối với BE thật. Máy chưa có Docker Desktop/WSL và chưa có file `.env` cho Compose. Cổng API Compose 18080 và MinIO 19000 chưa mở khi kiểm tra. Cần dựng stack BE local, chuẩn bị dữ liệu các luồng và cấu hình provider, worker, quyền và lượt AI. Chưa sửa repo BE.

## Bàn giao thư viện ảnh, thông báo, phản ánh và phục hồi AI (2026-12-05)

- Nhánh `feat/mobile-heritage-completion` từ `2d6d368`. Album thành viên dùng API hiện có. Trang khách đọc danh sách album do website chọn chia sẻ qua API public, phân trang ảnh và hỗ trợ xem toàn màn hình.
- Hộp thư IN_APP tiếp tục dùng `EventInboxController` và route sự kiện đã xác minh clan. Phản ánh trang dòng họ có thể gửi, xem danh sách cá nhân, làm mới chi tiết và xem kết luận do BE trả về. Người có quyền xử lý trên Web.
- Phục hồi AI kiểm tra lượt/quyền qua BE, chọn JPG/PNG, xác nhận, cấp vé kho đăng ký, PUT ảnh, finalize và gửi yêu cầu với khóa gửi lại ổn định. Người dùng mở lịch sử, làm mới trạng thái, xem lỗi hoặc ảnh kết quả ký sẵn. Đối chiếu BE `44effb825d810b9de4e583f7a28c64be4db0b352` và FE Web `f8f73b9dec8c75faa02be9da2fc47fae2ff68e2d`. Endpoint và dữ liệu demo tại [API contract](docs/api-contract.md).
- Dart format và diff check đạt. Flutter 3.29.3 analyze sạch, 80/80 test đạt, build APK Android debug thành công với JDK 17. Flutter 3.50.1 không tương thích Gradle 8.10.2 của runner hiện tại. Đã dùng lại Flutter 3.29.3 theo cấu hình CI.
- Chưa demo đầu cuối với BE staging hoặc nhà cung cấp AI. Cổng 18084 xác nhận là preview cục bộ. Cần origin BE test, website PUBLIC có album, thông báo IN_APP, quyền gửi và xử lý phản ánh, và tài khoản còn lượt phục hồi khi BE đã bật kho riêng, worker và nhà cung cấp AI. Không có thay đổi BE/FE.

## Bối cảnh
Đồ án VietLineage (gia phả số và quản lý họ tộc Việt Nam). Mobile dùng chung Spring Boot REST API với FE Web. Repo Mobile độc lập. Nguồn chuẩn và quy tắc: AGENTS.md. Contract nền: docs/api-contract.md.

## Quyết định hiện tại
- Flutter/Dart, Provider/ChangeNotifier, Dio, GoRouter, Flutter Secure Storage.
- 8 package theo tài liệu mobile của FE; không chuyển sang cấu trúc repo mẫu nguyên xi.
- Màu Web xanh rừng/kem/vàng; UI tiếng Việt.
- BE quyết định quyền và dữ liệu; không fallback mock.
- Chọn lại dòng họ khi mở app; chưa lưu activeClanId qua lần chạy.
- Feature mới dùng branch riêng; không tự push main.

## Trạng thái code (đã viết, chưa xác nhận chạy)
- Base main: 93b93e16936e760150fdd66b9f8ff0cbf287f804 trước commit tài liệu rules.
- Có bootstrap/router/theme, login/restore/logout, secure token storage, GET refresh/retry, chọn clan, list cây và sự kiện, hồ sơ account, loading/error/empty/pagination.
- Có test token pair, AuthController, refresh retry, paging, validation/mapping và widget login. Chưa chạy Flutter test.
- 8 endpoint đã đối chiếu tĩnh với BE/FE; xem docs/api-contract.md.
- Chưa có native runner Android/iOS và pubspec.lock.
- Chưa có graph tương tác, CRUD gia phả, quản lý thành viên, register/OTP/Google, thông báo, đóng góp/quỹ, website, quyền UI chi tiết, font Be Vietnam Pro.

## Verification / blocker
- Phiên tạo base đã xác nhận 24 file, kiểm tra cân bằng dấu ngoặc 19 file Dart; đây không phải kiểm tra cú pháp đầy đủ hay build.
- Chưa chạy flutter pub get, flutter analyze, flutter test, build APK/iOS hoặc API live vì thiếu Flutter SDK/môi trường chạy. Không khẳng định app đã chạy thành công.
- Phiên rules trước chỉ thay đổi tài liệu. Phiên rubric refactor Mobile, không đổi FE/BE; đã tách models/repositories/mappers, router/DI, screens/widgets, quản lý text/route/size/color/icon/endpoint tập trung, lazy paging controller và list builder, thêm test mapping/validation/paging/login/workspace và mutation không replay. Bảo toàn phần chào và hướng dẫn chọn dòng họ, tập trung icon; kiểm tra import/export nội bộ của các file sinh ở commit refactor. Native runner, lockfile, Flutter format/analyze/test/build và live API vẫn chưa được xác nhận.

## Việc tiếp theo (đề xuất, chưa thực hiện)
1. Sinh runner Android/iOS không overwrite source; flutter pub get, commit lockfile.
2. Chạy format/analyze/test/build; sửa lỗi thực tế trước khi mở rộng.
3. Smoke test login/refresh/logout và chọn clan bằng BE test/staging.
4. Triển khai đọc graph gia phả và màn hình thành viên theo contract; sau đó ưu tiên feature do team thống nhất.

## Mẫu bàn giao mỗi phiên có thay đổi code
- Ngày, task, branch/commit (nếu có):
- Đã sửa / file liên quan:
- Contract / ref đã xác nhận:
- Test đã chạy + kết quả thật:
- Chưa chạy / blocker / known issue:
- Việc tiếp theo:

Cập nhật các mục liên quan, không ghi token/password/OTP hoặc dữ liệu thật của người dùng.

## Kiểm tra bổ sung của phiên rubric
- Tách state AuthController thành field riêng tư/getter; UI không sửa trực tiếp.
- Import/export nội bộ của file tạo mới đã được đối chiếu với danh sách tree trước commit. Chưa có Dart analyzer.
- Đã thêm cấu hình Flutter checks; chưa có kết quả CI xác nhận. Format check tạm advisory vì chưa chạy formatter tại môi trường này. Native runner chỉ được sinh tạm nếu workflow chạy; chưa commit Android/iOS hay lockfile.

## Bàn giao Sự kiện
- Branch feat/mobile-events từ b5fc89f97cd4c30980432425dc982cb67d1dff76; PR base rubric #1 còn mở tại lúc bắt đầu. Không tự tạo PR mới hoặc merge.
- FE ref 848586e2479b999704ec094445fc03029cfad945; BE ref 44effb825d810b9de4e583f7a28c64be4db0b352. Xem docs/mobile-events.md.
- Đã viết lịch tháng, lọc, detail, draft/update/publish, lựa chọn người giỗ/người phụ trách, địa điểm đã lưu/tạo từ map proxy, xem trước ngày giỗ, mở bản đồ ngoài, quản lý reminder IN_APP và inbox/đánh dấu đã đọc.
- Chưa có embedded Goong map, push OS, tạo hàng loạt ngày giỗ, media/finance, preference thông báo. Không giả lập.
- Chưa kiểm thử live BE hay trên thiết bị; native runner/lockfile chưa commit. Kiểm tra Actions và manual test trước merge. Không thay đổi FE/BE.

- Sửa lỗi analyzer base login_screen.dart (const ConstrainedBox) phát hiện từ Actions run 47270573467; bổ sung xem bản nháp chưa ấn định ngày và đọc member detail có scope. Chưa xác nhận CI mới.

- CI 47271633631: pub get thành công; analyze không còn lỗi compile nhưng báo 6 lint curly_braces_in_flow_control_structures. Đã sửa sáu vị trí; chờ kết quả CI commit mới. Thêm 4 file test feature, chưa xác nhận pass.

## Bàn giao hoàn thiện Sự kiện
- Remote main xác minh đúng 481b4ad2c6d31a1e4019067fa36368715f166096; không truy cập được E:\SEP490_FE\VietLineageMB, không kiểm tra local HEAD/working tree hay thay đổi chưa commit. Chỉ tạo branch remote riêng; không tạo PR/merge. Không sửa FE/BE.
- Code: upcoming, search tên/địa điểm, trạng thái giờ VN, owner probe độc lập, giữ tab, chỉ đường, inbox dùng chung theo account + resolve clan + preferences, guest access riêng, rebase version conflict. Xem docs/mobile-events.md.
- CI gốc run 47272260782: pub get, analyze, tests, tạo runner pass; Android build fail với Java 25/Gradle 8.10.2. Run 47273193927 ở commit pin JDK 17: pub get/analyze/test/runner/Verify Gradle JVM pass tại lần kiểm tra; build Android debug PASS, log VIETLINEAGE_GRADLE_JVM=17 và Built app-debug.apk; artifact đã upload. Kết quả này chỉ áp dụng commit pin JDK 17, chưa phải feature cuối.
- Giữ Flutter 3.29.3 CI; AppDropdown thay 3 chỗ DropdownButtonFormField tránh API initialValue mới (deprecation sau 3.33). Chưa chạy SDK 3.41.6 local. Không có Flutter/Android SDK, thiết bị hoặc BE test trong phiên chat; chưa smoke test live.
- Hiếu cần dùng AppRoutes.notifications và EventInboxController; chưa phối hợp trực tiếp. Chưa cấu hình OS App Links do thiếu domain và assetlinks; không có push OS, không thêm finance/donation/admin cancel-delete.

- Bổ sung 5 file regression test: tìm tiếng Việt/địa điểm, lịch độc lập quyền/đổi clan đang tải, phase qua nửa đêm, thông báo hai clan/preferences, guest token/revoke/expiry/màn nhỏ, 409 rebase. Giữ test cũ partial publish. Chưa có kết quả CI cho test mới khi ghi dòng này.

- CI run 47273872642 (trước regression tests mới) analyze và test PASS; CI 47274198313 đã format file sửa và phát hiện 14 lint do format làm if thành nhiều dòng. Đã sửa tất cả 14 vị trí và thêm dấu ngoặc ở test guest theo run 47274396896. Chạy formatter trong CI working copy, patch tải ở Actions, chưa commit toàn bộ kết quả formatter. Kiểm tra workflow cuối trước merge.

- Remote main cập nhật trong phiên: c85f1f5151c29e116ff970356c4c19c7ad582b27 là merge PR #3 với parent 6a93823; các commit test/lint sau đó vẫn chỉ ở feat/mobile-events-completion. Không sửa main, không tự tạo PR. Test guest bổ sung mất mạng rồi retry với grant cũ; chưa xác nhận pass. Run 47274686085 cho commit 51af1eb đang chạy tại thời điểm rà soát.

- Xác minh cuối: Actions run 47274686085 (51af1eb) Format changed Dart files PASS, Analyze PASS, Unit and widget tests PASS; Android build chưa kết thúc. Commit 0a2bb1d bổ sung case mạng guest, run 47274878054 chưa có kết quả khi bàn giao. Không đánh đồng CI test fixture với smoke test Android/BE thật. Không merge cho tới khi run cuối pass.

## Rà soát sau PR #3
- Remote main c85f1f5151c29e116ff970356c4c19c7ad582b27; nhánh mới từ cb63126 (kế thừa fix/test chưa merge). Không truy cập được ổ E: hay working tree local. Không sửa BE/FE, không tạo PR.
- Run 47274328187 tái hiện 14 lint; run 47274997764 trên cb63126 đã pass format step/analyze/test/JVM17/build APK, artifact vietlineage-debug-apk. Đây là bản trước thay đổi mới, không coi là CI commit review.
- Đã sửa thứ tự quyền/list, conflict confirmation, responsible null/blank, form giữ input, invitation parser theo FE WebsiteSharing.tsx, Back, inbox nonblocking, test response order/guest/notice/mapper. Xem docs/mobile-events.md. Chưa xác nhận CI cuối khi ghi dòng này; chưa chạy Android/BE test vì không có thiết bị, BE test URL hoặc tài khoản thử nghiệm được cấp. Hướng dẫn APK trong README.md. Chưa trao đổi trực tiếp Hiếu; dùng route/controller inbox chung hiện có.

- Run 47276324102 chạy dart format thành công, analyze chỉ còn 2 lint const ở test mới. Đã lấy source format từ CI, xác minh khớp source trước format (bỏ whitespace/trailing comma), sửa 2 lint const, commit định dạng 40 file; bỏ format advisory đối với các file sự kiện sửa từ 481b4ad, gate kiểm tra format không sửa source. Giữ JDK 17, Android debug manifest cho HTTP BE test. CI commit mới chưa xác nhận.

### Kết quả nghiệm thu CI phiên này
- Code review d86e24f: [Actions run 47276706549](https://github.com/phonglvn21204/VietLineageMB/actions/runs/47276706549). Check committed formatting of event-related Dart files: success; Analyze: success; Unit and widget tests: success; Verify Gradle JVM: chưa kết thúc; Android debug build: chưa kết thúc; Run actions/upload-artifact@v4: chưa kết thúc.
- Chưa có APK của code review tại lần kiểm tra cuối. APK phiên trước: [run 47274997764](https://github.com/phonglvn21204/VietLineageMB/actions/runs/47274997764/artifacts/15812759944), chỉ dùng để đối chiếu, không phải bản sửa mới.
- Kiểm thử thiết bị Android + BE test: CHƯA CHẠY cả owner, member và guest; không có thiết bị/BE test/tài khoản được cấp cho phiên chat. Không dùng kết quả unit/widget test thay nghiệm thu thật. Nhánh review không merge tự động; không sửa FE/BE.
- Commit tài liệu này chỉ cập nhật bằng chứng kiểm tra của d86e24f, không thay đổi code hoặc workflow.

## Rà soát sau PR #4
- Remote main 13d8126e4710bf697c9cdd51da2238b2ef3ba78a; branch 2b0453d có cùng tree, fast-forward lên 13d8126, giữ toàn bộ commit; không sửa main. Không có Flutter/Android SDK/BE test được cấp trong phiên chat; thao tác bằng GitHub connector, không checkout local.
- Sửa lịch phóng chữ và xử lý conflict lời nhắc, hai mã BE riêng, giữ input và xác nhận, khóa ghi khi mất quyền/hủy/xóa. Regression widget calendar và reminder, API fixture version/permission. Xem docs/mobile-events.md. Chưa có kết quả cuối CI tại thời điểm ghi.
- Smoke test Android với BE test chưa chạy: owner tạo nháp → phụ trách → công bố → sửa lời nhắc; member tìm tên/địa điểm → chỉ đường → thông báo hai clan; guest lời mời → Back → mã sai/hết hạn/thu hồi. Không thay đổi cancel/delete/finance, OS push, Goong, Donation.

- CI 47319479589 tái hiện RenderFlex overflow 52 px ở lịch chữ 2,5×. CI 47320002029: analyze pass, 45 test pass/4 fail (2 test chưa dispose semantics, 2 test spinner chạy khi chờ xác nhận). Đã sửa và CI 47320414713 trên f2742b06: dart format, analyze, toàn bộ unit/widget test pass; build chưa hoàn tất tại lần kiểm tra. Đã commit formatter và khôi phục workflow format gate nguyên bản, không tắt lint. CI commit review sẽ xác minh lại source đã commit.

### Kết quả kiểm tra sau PR #4
- [Run 47320414713](https://github.com/phonglvn21204/VietLineageMB/actions/runs/47320414713) trên f2742b06eab773188684641bece4e49e84b52791: dart format (48 file kiểm tra, 0 changed sau format), flutter analyze No issues found, 49/49 test pass (9 ca mới), Gradle JVM=17, APK debug build và upload PASS. [Tải APK](https://github.com/phonglvn21204/VietLineageMB/actions/runs/47320414713/artifacts/15833521414) (93.909.900 bytes ZIP).
- Commit review b50ccbd91bb7daaecbbac45a8ce6374e066490c6 giữ nguyên source app của f2742b06, chỉ chỉnh định dạng assertion test, tài liệu và khôi phục CI strict không format tạm. [Run 47320922901](https://github.com/phonglvn21204/VietLineageMB/actions/runs/47320922901): Check committed formatting of event-related Dart files: success; Analyze: success; Unit and widget tests: success; Verify Gradle JVM: chưa kết thúc; Android debug build: chưa kết thúc; Run actions/upload-artifact@v4: chưa kết thúc. APK của run này chưa xuất tại lần kiểm tra.
- Android/BE thật: chưa có SDK/thiết bị hoặc BE test và tài khoản test được cấp; cả ba luồng owner/member/guest theo yêu cầu chưa chạy thực tế. Dùng APK debug và hướng dẫn README để nghiệm thu local. Không đánh đồng 49 test tự động với nghiệm thu thiết bị.
- Commit bàn giao tài liệu chỉ thêm bằng chứng CI, không sửa app/test/workflow; không push main, không force-push, không tạo/merge PR.

## Đồng bộ UI Web — 2026-12-04
- Base Mobile 7569003c075bd1418c39e41652be0076463cbc65 (merge PR #5); nhánh fix/events-review-readiness trước thay đổi ở 7464c13, là ancestor của base. Dùng GitHub connector do terminal không truy cập GitHub, không có local Flutter/Dart/Android SDK.
- Tham khảo Web 848586e2479b999704ec094445fc03029cfad945: tokens.css, LoginPage, ApiDashboardPage, ApiEventsPage, ApiEventDetailPage, ApiEventFormPage, MonthCalendar. Bundle logo và Be Vietnam Pro 400/500/600/700 (SHA blob khớp Web), giấy phép SIL OFL 1.1 trong assets/fonts, nguồn trong assets/README.md.
- Theme dùng chung, login card/logo, chọn clan, Trang chủ, thông báo trên header, lịch/list và bộ lọc bottom sheet, event card/chi tiết/form chia phần. Giữ nguyên API, route, controller, IndexedStack giữ tab, owner/member/guest và test regression hiện có. Theme áp dụng cây/hồ sơ/inbox/guest. Không thêm thống kê giả, không mở rộng finance/administration.
- Chưa chạy formatter/analyzer/test/build local, chưa có ảnh trước/sau hoặc smoke test thiết bị/BE thật. Kiểm tra GitHub Actions của commit mới; chưa xác nhận kết quả khi ghi. Cần rà 320/393 dp, chữ lớn, bàn phím, tên dài và toàn bộ luồng quyền trước PR.

- Run 47326855387 cho 2c61966: pub get PASS; strict dart format FAIL (56 file, 6 cần format); analyze/test/build bị skip. Tạm thêm bước xuất source đã format trong CI khi gate fail, không bỏ gate. Sẽ khôi phục workflow ban đầu sau khi lấy formatter output. Bổ sung test theme/logo và card ở 320/393 dp, scale 1.0/2.5; chưa xác nhận pass.

- Run 47327234096: pub get PASS; strict format FAIL (61 file, 11 cần format); bước xuất source format PASS. Đã đối chiếu đủ 11 source sau formatter, giữ nguyên nội dung ngoài whitespace/trailing commas, khôi phục workflow strict gốc tại 7569003. Analyze/test/build của commit format chưa xác nhận.

- Run 47327438489 (fd4d4eb): pub get/strict format/analyze PASS; 52 test pass, 2 test fail ở 320/393 dp scale 2.5 vì tap khi nút ngoài viewport; build skip. Đã chuyển avatar clan lên trên tên ở text scale lớn và thêm pump sau cuộn, kiểm tra hit test thực tế, giữ đủ 4 tổ hợp responsive; chờ CI xác nhận.

## Hoàn thiện UX Sự kiện sau PR #6 — 2026-12-04
- Base ccbe5cd0c257d16b1a0a128ad1ed45cd8ee360a5, branch cũ 4700792 là ancestor; GitHub connector, không checkout local. Giữ theme/font/logo, API/route/quyền/version và test trước đó. Tham khảo ApiEventsPage/ApiEventFormPage của Web, không sửa Web/BE.
- Filter sheet giữ draft cục bộ, Apply mới gọi controller, reset/cancel không đổi state; giữ ngày/tháng/search khi lọc. Upcoming giữ status PUBLISHED theo contract, bộ lọc status tháng không bị ghi đè khi lọc upcoming. Thêm mode chips và empty actions. Form validation map typed field dùng cùng quy tắc controller, lỗi cạnh trường + focus/scroll, khóa submit khi busy/confirm. Map URL search/directions kiểm tra tọa độ finite/range và fallback address, giữ consent.
- Chưa chạy SDK local; CI strict format tạm thêm xuất formatter output khi fail, không bỏ gate; sẽ khôi phục workflow khi commit format. Chưa xác nhận test/build/ảnh thiết bị/BE thật. Không thêm dashboard upcoming.

- Bổ sung regression filter draft/cancel/apply/reset, empty search/filter, inline validation + focus trên 320/393 dp với text scale 1/2.5, URL map + consent. Các fixture test không kết nối BE thật. Chưa xác nhận CI tại thời điểm ghi.

- Run 47330211730 và 47330412592: pub get PASS, strict format FAIL, formatter export PASS; analyze/test/build skip. Đã lấy và đối chiếu 10 file Dart format (whitespace/trailing comma), khôi phục workflow gốc strict, điều chỉnh finder cuộn test không chọn nhầm scrollable trong TextField. CI commit tiếp theo chưa có kết quả.

- Run 47330585501 (4c0ff0d): pub get/strict format/analyze PASS; 63/67 test pass (4 form responsive, empty search/filter, URL map, toàn bộ test cũ đạt). 4 test filter fail do find.byType(OutlinedButton) không match subtype OutlinedButton.icon; sửa tìm bằng label thực tế, giữ nguyên assertion và 4 tổ hợp. Build skip. Thêm đóng keyboard trước mở sheet, không xóa query. CI bản sửa chưa xác nhận.

### Kết quả nghiệm thu UX Sự kiện
- Code 29657d4bec8f23db55243be81d4d05a7f578631e; [CI 47330930670](https://github.com/phonglvn21204/VietLineageMB/actions/runs/47330930670): pub get, strict format, analyze, toàn bộ unit/widget tests và sinh Android runner PASS (67 ca theo bộ test không đổi so với run trước). Verify Gradle JVM: chưa xác nhận; APK build: chưa xác nhận; upload artifact: chưa xác nhận. Chưa có artifact APK tại lần kiểm tra.
- Regression fixture 320/393 dp x 1/2.5 cho filter/form, focus và scroll lỗi, URL/consent, empty actions pass. Chưa kiểm tra IME thực, mọi trạng thái UI hoặc tên dài trên thiết bị; không có Flutter/Android SDK, emulator, BE test hoặc tài khoản test trong phiên chat, terminal không resolve github.com. Không chụp ảnh giao diện thật. Kiểm thử tay owner/member/guest, keyboard, tên dài, lọc với BE thật và mở Google Maps trước merge. Commit bàn giao chỉ cập nhật memory, giữ nguyên code/test/workflow; không tạo PR, không sửa main/FE/BE.

## Android runner local — 2026-12-04
- Working tree main tại 13d8126. Tạo runner Android bằng Flutter 3.29.3, thêm quyền Internet ở manifest chính và HTTP ở manifest debug. AGP dùng NDK 27.0.12077973 theo các plugin hiện tại. Không sửa hợp đồng BE/FE.
- Cấu hình Flutter local dùng Microsoft JDK 17 do Gradle 8.10.2 lỗi khi dùng Java 25 của Android Studio. Chạy pub get sau khi tạo runner để sinh GeneratedPluginRegistrant.
- Flutter analyze không lỗi, flutter test 40/40. Build APK debug thành công và xác nhận màn hình Đăng nhập mở trên emulator-5554 với API_BASE_URL=http://10.0.2.2:18080.
- Backend cổng 18080 chưa mở khi kiểm tra. Chưa thử đăng nhập với BE thật, chưa tạo runner iOS. Các thay đổi runner chưa commit.

## Tài khoản preview local — 2026-12-04
- Thêm máy chủ fixture Node trong test/preview/local-api.mjs, chỉ bind loopback 18080, biệt lập khỏi BE thật. Hướng dẫn khởi động và tài khoản hư cấu trong README.
- node --check và smoke HTTP đăng nhập, account, clan, cây, danh sách/chi tiết sự kiện, tạo nháp và công bố đều đạt. Dữ liệu giữ trong bộ nhớ. Không đổi mã Flutter hoặc contract BE.
- Máy ảo emulator-5554: đã xác nhận đăng nhập và mở không gian Họ Nguyễn qua adb reverse tcp:18080 tcp:18080 và API_BASE_URL=http://127.0.0.1:18080.

## Tiện ích dòng họ — 2026-12-04
- Nhánh feat/mobile-heritage-feedback-ui. Thêm lối vào Thư viện ảnh, Phục hồi ảnh AI, Thông báo và Yêu cầu phản ánh từ Trang chủ. Thông báo tái sử dụng EventInboxController và AppRoutes.notifications.
- Thư viện có hai album mẫu, ba ảnh minh họa lấy từ tài nguyên hiện có của VietLineage Web và trình xem thu phóng. Phục hồi ảnh hỗ trợ chọn ảnh mẫu và mục tiêu. Phản ánh có chủ đề, tiêu đề, nội dung. Chưa nối API lưu ảnh, xử lý AI hoặc gửi phản ánh.
- Flutter 3.29.3: format, analyze sạch, 43/43 test đạt. APK debug build/cài thành công; đã mở cả bốn mục trên emulator-5554 với máy chủ preview local. Chưa kiểm thử thông báo với dữ liệu backend thật.

## Đồng bộ UI web/mobile — 2026-12-04
- Nhánh feat/mobile-heritage-feedback-ui. Đối chiếu token web và các trang Heritage, Restoration, Notifications, Requests. Thêm Be Vietnam Pro kèm OFL, đồng bộ theme chung, ảnh bìa Trang chủ, tìm album, các bước phục hồi, lọc thông báo và tab phản ánh.
- Flutter 3.29.3: analyze sạch, 43/43 test đạt. Build và cài debug trên emulator-5554; đã mở cả bốn mục trong preview local. Luồng ghi album, xử lý AI và gửi phản ánh vẫn chưa nối dịch vụ. Lọc thông báo áp dụng trên các trang đã tải.

## Quay lại trong không gian dòng họ
- Từ tab Gia phả hoặc Sự kiện, nút trên thanh tiêu đề và Back Android chọn lại tab Trang chủ của dòng họ đang mở. Từ Trang chủ, nút Đổi dòng họ tiếp tục về danh sách dòng họ. Điều hướng màn con giữ nguyên.
- Flutter 3.29.3: analyze sạch, 44/44 test đạt. Build debug và xác nhận hai thao tác trên emulator-5554 với Họ Nguyễn mẫu.

## Tiện ích dành cho thành viên dòng họ
- Đối chiếu FE Web backend-heritage/backend-reports/backend-restoration và BE ref 44effb825d810b9de4e583f7a28c64be4db0b352 (ClanMediaAlbumController, ClanMediaAssetController, ReportController, RestorationController, tài liệu storage). Thư viện đọc album có phân trang và tìm kiếm, thêm ảnh qua ticket PUT có allowlist, không chuyển Bearer sang kho; phản ánh trang dòng họ có UUID ổn định khi thử lại và xem biên nhận. Thông báo tiếp tục dùng repository hiện có.
- Quyền AI dựa trên phản hồi API restoration-usage. Thành viên nhận 403 và thấy giải thích. Xử lý AI của chủ dòng họ, phản ánh theo đối tượng hồ sơ/quan hệ/bài viết và sửa/xóa ảnh chưa nối.
- Flutter 3.29.3: analyze sạch, 48/48 test, APK debug build tốt. Smoke HTTP trên fixture cô lập: đăng nhập thành viên, album, phản ánh, từ chối AI, PUT ảnh và đọc lại bytes đều đạt. Chưa nghiệm thu với Spring Boot staging/kho lưu trữ thật.
- Máy ảo emulator-5554 dùng preview riêng cổng 18084: đăng nhập member, mở Thư viện, Thông báo, thấy giới hạn quyền AI và gửi phản ánh mẫu thấy Chờ xem xét. Chưa thử chọn ảnh Android và tải bằng UI; PUT/đăng ký/đọc ảnh đã thử qua HTTP preview.

## Hợp nhất feature/uionly với main — 2026-12-05
- Hai parent: feature bf449b0005c497542f08fb99e6d5df3420a11f11 và main 6d413b1d58d7c4c5a6c5ff3c30716a87a8911dba. Giữ lịch sử, không force-push hoặc sửa main. Tạo merge tree từ main, áp dụng 48 file chỉ feature thay đổi bằng blob gốc; 9 file chung rà thủ công. Font và OFL trùng SHA giữ nguyên.
- Giữ design system và event UX main; ghép cover ảnh, bốn tiện ích Trang chủ, back về home, notification search/unread + styling unread, header inbox, hợp nhất assets/strings/dependency image_picker. Không thay đổi API của đồng đội hay controller Sự kiện. Android runner feature giữ nguyên; CI tạo wrapper thiếu và giữ strict format. Không có SDK/BE thật trong phiên chat, chưa chạy test/build ở thời điểm merge commit.

- CI push 47389125661 và PR 47389132863 của b357cf3: pub get PASS; strict format FAIL (79 file, 2 cần format), formatter export PASS; analyze/test/build skip. Đã đối chiếu nội dung 2 file Dart sau formatter (whitespace/trailing commas), commit chuẩn hóa và gỡ bước export tạm. Giữ strict gate và khắc phục wrapper thiếu, chưa xác nhận CI tiếp theo.

## Donation & event finance — phase 1 foundation
- Base 2d6d368211735a07d2b3bcf13cf5b81980de7b5f; BE 44effb825d810b9de4e583f7a28c64be4db0b352; Web 9bb65a5101bfa88aac91c7a76ce09d26b3c4bb32. Read controllers, DTO, service access and Web repository/model/payment/idempotency/bank/refund/proof. Contract inventory docs/mobile-donation-finance.md. Implemented scoped member repository, money/QR mapper, secure opaque idempotency guard, transport headers (no auto replay). No live BE; UI and other phases not yet in this foundation commit.

- Member UI phase: home and event entry, campaign list/detail/totals, VND form, idempotent create, detail/history, validated QR + copy, bounded 4s poll while foreground/current route, resume read, expiry/partial/full refund labels. Actual owner/finance/refund/proof/notification writes not implemented. CI unverified; no BE account/emulator.

- CI foundation 47394193332 pub get passed but formatter found malformed ApiClient generated insertion; rebuilt from pinned main using literal replacement. Added domain rejection handling and fixture tests for integer VND, QR allowlist/expiry, idempotency timeout/key reuse, double submit and session change. New CI pending.

- Run 47394751637 pub get passed, strict format found 18 Dart files; export step passed, no syntax errors. Verified all 18 exports equivalent modulo whitespace/trailing commas, included CI-generated pubspec.lock (crypto 3.0.8) and restored original strict CI. Analyze/test/build pending on new commit.

- CI 47395077268 pub get/strict format PASS; analyze found 3 curly-braces lint (no compile errors). Fixed exactly those 3 blocks. Test/build not yet verified.

- Phase finance read-only: event plan and budget items, report (bank/cash separate, signed balance/available, SANDBOX/LIVE, settled snapshot), own cash receipts and BE-visible expenses. New route from event detail. No plan/cash/expense/settlement mutations enabled. Scope validation plan/event/user and server authority; no fake totals. New commit not verified yet.

- Bank Hub owner entry: GET status as BE permission probe (no event-responsible inference), account list pagination, link/unlink/reactivate hosted flow by connection version, refresh by account version. Exact HTTPS environment host allowlist, transient URL only, reload on return/8s bounded while pending, missing URL wait until expiry, display SANDBOX/LIVE. No provider callbacks or fake status. CI and live SePay pending.

- Verified phase 1 at c315f7b92b765f1272ee159a49bc67ae03cac756: [CI 47395374563](https://github.com/phonglvn21204/VietLineageMB/actions/runs/47395374563) pub get, strict format, analyze (no issues), 79 tests, JDK 17, APK build/upload all PASS. [Debug APK zip](https://github.com/phonglvn21204/VietLineageMB/actions/runs/47395374563/artifacts/15873721020) is phase 1 only, not the final Bank Hub/finance build.
- Later Bank Hub/finance CI 47396014731: strict format failure; 15 formatter outputs compared against source, committed. 47396597843: format PASS, analyze 3 brace lints, fixed. 47396820178: format failure limited to 2 new test files; committed verified formatter outputs and restored original strict workflow. Added widget fixtures for campaign form 320/393 dp x 1/2.5 text scale with simulated keyboard inset and Bank Hub URL validation. Latest code 87e2423fc312f97faa08927ca0d1b7abb44b4e37, [CI 47397020272](https://github.com/phonglvn21204/VietLineageMB/actions/runs/47397020272) pending at write time; do not treat earlier APK as latest.
- Remaining: owner campaign/funds management and reconciliation, member refund request/withdraw and owner refund approval/transfer, donation notifications, proof upload/download, finance plan/cash/expense mutations and settlement, owner ledger. Backend/API contract inventory is not implementation. No BE staging credentials/emulator/SDK local, no real money transfer or hosted SePay smoke test, no actual screenshots. Unknown-outcome persisted fingerprint does not store body: after restart, exact input/version must be reconstructed, otherwise block and reconcile before a new write. Only branch codex/mobile-donation-finance updated; no main, no force-push, no PR.

- PR #9 checks (push 47397134356, pull_request 47397311666) passed strict format/analyze but failed both campaign responsive cases at text scale 2.5: first finder throws StateError before lazy form is built. Replaced with stable amount key, vertical scrollable finder and actual hit-test/validation assertions; retained all four viewport/scale combinations. New CI pending; no live backend verification.

## Bộ tài nguyên Web cho Mobile — 2026-12-05

- Nhánh `codex/mobile-web-assets`, nền Mobile `576052704bc428122e73c71d8b83234e0c991961`; nguồn Web `9bb65a5101bfa88aac91c7a76ce09d26b3c4bb32`, public/assets. Thêm 22 file ảnh/SVG còn thiếu và Dancing Script kèm SIL OFL, giữ nguyên bốn ảnh và bốn weight Be Vietnam Pro hiện có. Không thay dependency hoặc pubspec.lock; không sửa Web/BE.
- Gói dưới assets/brand, heritage, website-themes; đăng ký pubspec và AppAssets. Có manifest 31 file ảnh/font với SHA-256, nguồn/kích thước/phạm vi dùng, catalogue thumbnail, docs/mobile-visual-assets.md và prompt đầy đủ docs/ai-prompts/mobile-web-assets.md. Giữ README nguồn theme; không đưa năm ảnh rồng dựng lại có nguồn gốc ảnh ban đầu chưa rõ vào Mobile.
- Đã xem catalogue, xác minh 31/31 file khớp hash Git blob nguồn Web, XML SVG hợp lệ và raster decode được; tất cả 26 hằng đường dẫn ảnh trong AppAssets tồn tại. familyWebsitePreview là ảnh preview website có UI, không phải chân dung/kết quả AI; alias familyMemoryPhoto cũ giữ nguyên ceremony-01.jpg.
- Kiểm tra trong bản sao tạm, Flutter 3.41.6: format file đổi PASS; 84/84 unit/widget test PASS; flutter build bundle --debug --no-pub PASS; 31/31 ảnh/font trong bundle giữ đúng hash. flutter analyze có 1 info deprecated_member_use ở member_reports_screen.dart:203, đã có từ nền do SDK local mới hơn CI, không phải lỗi compile hoặc phát sinh từ gói ảnh. Không sửa file ngoài scope để xử lý info này.
- Chưa thay layout màn, icon launcher/splash native hoặc kiểm thử Android/BE thật. Prompt giao AI gắn ảnh hợp màn, giữ ảnh API/QR/minh chứng và phân quyền, sửa branding native bằng logo gốc, kiểm tra 320/393dp và text scale 1/2.5. CI Flutter 3.29.3/build APK của commit mới cần kiểm tra sau push; không coi kết quả asset bundle là APK.
- Kiểm tra Git blob sau push phát hiện sáu SVG có hash working copy CRLF khác blob LF. Đã chuẩn hóa SVG theo byte Git blob Web, thêm .gitattributes bắt buộc LF, cập nhật manifest và kiểm tra 31/31 file trong index lẫn Flutter bundle cuối đều khớp. Không thay nội dung hình hoặc layout. CI 47404024074 của commit chuẩn bị 292ac19 đã pass strict format/analyze/test ở Flutter 3.29.3; APK chưa kết thúc tại lúc ghi.

## Tích hợp hình ảnh Web — 2026-12-05
- Nhánh codex/mobile-web-assets, parent e0ee181f112c5343c600e91547ebfaa3e08ccd3d; đối chiếu Web 9bb65a5101bfa88aac91c7a76ce09d26b3c4bb32 (AuthPanel, HomePage, ApiWebsitePage, ApiGuestWebsitePage, CSS). Giữ asset gốc, font, route/API/controller/quyền, không sửa dependency hoặc lockfile.
- Login có banner nhà cổ, ẩn khi IME mở hoặc màn thấp; chọn dòng họ có logo ứng dụng riêng, không dùng làm avatar; Home giữ bìa từ đường và ghi rõ minh họa. Thư viện thành viên và màn preview phục hồi (sau kiểm tra quyền) có ảnh nghi lễ riêng có chú thích, decode theo kích thước/DPR; không đổi dữ liệu album, ảnh mẫu đã có, trạng thái 403 hay nút AI đang disable. Bỏ qua website preview có UI và hoa văn vì chưa có màn website/theme thật; không thêm vào guest event/finance.
- Android: nguồn logo Web thực tế có nền caro opaque. Task Gradle sinh biến thể native riêng, bỏ nền neutral sáng, crop và giữ tỷ lệ mark, giấy kem, launcher thường/tròn mdpi–xxxhdpi và adaptive API 26+, splash legacy và API 31+ cho day/night. Không đổi package, signing, network; không có iOS. PNG sinh trong build/generated/brandRes, không commit build output; manifest trỏ resource mới, xóa icon Flutter cũ.
- Thêm fixture login 320/393dp x text scale 1/2.5 với inset bàn phím, giữ test cũ và cập nhật thao tác cuộn preview phục hồi. Kiểm tra tĩnh anchor thay thế và phạm vi file; terminal không resolve GitHub, không có Flutter/Dart/Android SDK/thiết bị/BE test. Chưa chạy format/analyze/test/build hoặc xác nhận hình ảnh native trên thiết bị. CI strict sẵn có chạy khi push; không coi fixture là live BE. Cần xác nhận CI chính commit, smoke API <31 và >=31, ảnh màn hình, tên dài, Back, lỗi/empty/permission trước PR.

- CI 47406475261 và 47406691577: pub get PASS; strict format FAIL chỉ ở login_screen.dart và login_screen_test.dart; analyze/test/build bị skip. Đã lấy chính output dart format của CI, đối chiếu nội dung ngoài whitespace/trailing comma giữ nguyên, khôi phục workflow gốc (strict). CI commit mới chưa có kết quả lúc ghi.

- Nghiệm thu code 5c3bda7863a4471aad75af0872ac166c3bd0677e: [CI 47406923915](https://github.com/phonglvn21204/VietLineageMB/actions/runs/47406923915), Flutter 3.29.3: pub get success; strict dart format success; analyze success; toàn bộ unit/widget test success; Verify Gradle JVM in_progress; APK debug pending; upload artifact pending. Trạng thái ghi tại lần kiểm tra, không suy diễn bước còn pending là pass. Chưa smoke test thiết bị/BE thật hoặc ảnh chụp launcher/splash trên Android <31 và >=31. Diff từ e0ee181: 27 file trước commit tài liệu này, không có thay đổi API, domain/application/data/session/router, dependency/lockfile hay workflow CI cuối. Chỉ push cùng nhánh, không tạo/merge PR.

## Dashboard / Events / Donations — 2026-12-05 (phần Sự kiện)
- Branch codex/mobile-dashboard-events-donations from main 5e92436b50e7a71aebffd5c41564526d1d2d2666, ancestor bcb4245 (branding CI 47407299306 success). BE main 21889c211390d615d3576ec82e253d8f8e8ba503 checked EventController, EventListRequest, EventResponse, EventServiceImpl, EventAuthorization, EventJsonInput/EventValidation, ClanController/ClanServiceImpl; Web ref 9bb65a5 currently returns 404, prior contract docs only.
- Calendar reads legacy fractional seconds (wire remains whole seconds); date picker clamps initial date; calendar marks honor search and status independently of selected day, color/type and multiple counts; time-phase filters map PUBLISHED server-side, default excludes CANCELLED client-side, scoped results/count; event cards show end/place/detail and owner edit. No backend/Web changes.
- Added regression tests for fractional read and calendar search. No Flutter SDK or device locally; CI format/analyze/test/build pending. Remaining dashboard persistence, broader stats, location/media, administration, donations/finance management and live verification not complete.

- Event management: BE current service requires owner, PUBLISHED→CANCELLED by POST cancel expectedVersion, DRAFT-only DELETE with query expectedVersion (no body), dependency conflicts authoritative. Added UI confirmation and block repeat after failure until fresh read; regression controller fixtures for owner, version, conflict and state. Transport query support does not add retries. CI not yet verified.

- Dashboard startup remembers only clan ID keyed by account ID in secure storage, writes after successful GET clan, validates stored clan on auth startup (BE ClanServiceImpl getClanById owner/ACTIVE only), 403/404 clears selection and shows chooser notice; network/storage failure falls back to chooser without logout or deleting preference. Explicit clan chooser and existing signed-in deep links remain independent; pending internal startup deep link preserved during restore. Dashboard label added, no mock statistics. No live verification yet.

- Donation overview now reads complete campaign and own-donation pages (100-page safety bound, dedupe ID), uses BE DonationFinancialServiceImpl.summary: netRecordedReceived for total receipts and purposeRecordedAmount (includes allocations) for per-purpose progress. No subtracting refunds twice; no target avoids division; >100% bar capped but label not capped. One-column cards and own receipts with campaign/status filters, dates and separate amounts; detail adds support/cancel rules/progress/event link. Personal confirmed amount is explicitly gross of refund and pending uses declared amount only; no legacy counted as confirmed. Owner-wide pending/ledger not implemented. Fixture tests cover multiple pages, failed summary and amounts; not yet CI verified.

- CI 47415609673: pub get PASS; strict format FAIL (22 files, no parser errors), diagnostics export PASS; analyze/test/build skipped. Applied exact formatter output (checked all 22 source equivalents modulo whitespace/trailing commas) in two commits, restored original strict workflow. Next CI pending.

- Location CRUD: BE 21889c2 LocationController, Create/UpdateLocationRequest, LocationResponse, enums, LocationServiceImpl. Owner-only manager with paged list, create/edit/delete and existing Goong autocomplete/detail; all type/visibility/admin divisions/description/coordinates fields; PATCH explicitly supported without version, delete maps LOCATION_IN_USE; no invented version or endpoint. Shared form reused in event creation; no embedded map (client key/SDK not established). CI pending.

- CI 47416012112: strict format passed, analyzer reported nullable fold inference and lint issues; addressed with explicit integer folds, braces and const. Location CRUD and fixes require a fresh CI run; no live BE/device verification yet.

- Finance read-only screen: BE EventFinanceAccess.plan masks missing and unauthorized/draft plans as 404. Map only the plan GET 404 to a neutral empty state (no invented permission or zero totals); leave report and other failures as errors. Add fixture mapper/repository/controller tests for integer VND, scope, and masked 404. Finance mutations remain unimplemented.

- CI 47416905598 (e09a49c): strict format, analyzer, unit/widget tests passed; Gradle/APK still pending when checked. CI 47417221778 (8be8a48): pub get passed, strict formatter failed only on new finance test; adjusted formatting without disabling any CI gate. Latest CI must confirm finance tests and APK. Web checkout unavailable (404), no local Flutter/emulator/BE integration or actual screenshots. Unfinished: full event overview counts and cross-month history, embedded Goong, event media, owner donation campaign/fund mutations, ledger/reconciliation, refund/proof/notification flows and event finance mutations. Do not treat this branch as feature-complete.

## Tiếp tục trước merge — 2026-12-05
- User đã cho phép PR/merge khi đủ toàn bộ phạm vi và CI xanh; chưa merge vì scope còn thiếu. Main vẫn 5e92436. CI 47416905598 đã PASS cả Gradle, APK, upload; 47417442514 chỉ lỗi formatter test tài chính. Lấy exact output từ 47417931872, xác minh không đổi logic.
- Thông báo donation: BE 21889c2 DonationNotificationController/ServiceImpl, DonationNoticeResponse, DonationNoticeRepository, DonationFinancialAccess/DonationNoticeWriter. Inbox account-wide paged, count, POST read không body; resolve donation detail do BE kiểm quyền, dùng clanId từ response để mở route độc lập workspace. Owner có thể đọc detail người khác nếu BE cho phép và kiểm lại owner; QR chỉ donor. Test transport no-body, session epoch. CI chưa xác nhận commit mới.
- Còn thiếu toàn bộ các mutation tài chính/quỹ/hoàn/đối soát/minh chứng, thống kê sự kiện và Goong/media. Không merge trước khi hoàn thành.

- Campaign lifecycle: BE 21889c2 DonationConfigurationController, CampaignCommandRequest, DonationCampaignLifecycle, DonationCampaignServiceImpl, DonationConfigurationMapper.stopped. Owner-only open/close/cancel confirmation, cancellation reason and expectedVersion, pre-open minimum-field hints; authoritative BE checks fund/account/event/finance. No automatic repeat; failed command blocks until explicit reload. Stop acknowledgement redacted, fetch detail and summary before showing full content. Fixture transport/state test. Create/edit/fund and remaining financial flows still pending.

- Owner ledger read: BE DonationFinancialController/ServiceImpl. Paged GET /clans/{clanId}/donations, strict clan scope, donor name, campaign/status filters of loaded pages, link to authorized receipt. Owner probe in controller; owner pending total scans complete ledger pages, sums only declared PENDING MVP amounts, null on incomplete/errors; event filter by matching campaign IDs. No manual review or proof writes yet.

- CI 47418674131 (5ed4731): strict format/analyze/all unit/widget tests PASS, Gradle/APK not yet confirmed at last check. CI 47419166317 (7a61181) failed format only; exact formatter output for 11 files applied in 85d110b, original strict workflow restored (no workflow diff from main). Clear stale receipt and campaign after failed authorized read, keep unresolved donation input. Full remaining scope still incomplete; no PR or merge executed. Latest CI pending; no live BE/device checks. EventMediaController confirms media upload/finalize/attach/detach/list/download exist; GoongMapsController is REST proxy only, no embedded tile/client config found there.

## Tiếp tục cấu hình đóng góp — 2026-12-05
- BE 21889c2 DonationConfigurationController, CampaignRequest/CampaignValues, FundAccountRequest/FundAccountResponse, DonationCampaignServiceImpl, FundAccountServiceImpl, DonationConfigurationLocks: owner-only POST/PATCH quỹ, PATCH immutable bank identity, expectedVersion; fund snapshot version changes on edit. Draft campaign create/edit supports name/purpose/rules/contact/target/Vietnam timestamps/event/fund selection, preserve old event/fund when unchanged; OPEN/CLOSED only supportContact, CANCELLED cannot edit. No automatic retry. UI and domain/repository/controller separated. Existing bank linking remains separate from declared fund accounts. CI pending; refund/reconciliation/proof, finance writes, media/map remain.

- CI 47419612181 (7ca6f95) passed strict format, analyze, all unit/widget tests, Gradle and APK/upload. CI 47420521813 exported exact formatter for 15 config files; 47420720967 passed format, analyzer found three braces lints and unused import. Fixed those and added config contract tests. New CI needed; no production calls or device verification.

- Bank reconciliation: BE 21889c2 SePayDonationController/SePayDonationServiceImpl/SePayBankEventMapper. Owner-only paged transactions incl direction/reason/status; REVIEW_REQUIRED only, MATCH credit with pending same-amount candidates, IGNORE with reason, expectedVersion and no client payment success inference. Server may still return REVIEW_REQUIRED after attempted MATCH. No callback invoked. CI pending.

- Refund/request operations: BE 21889c2 DonationFinancialController, DonationFinancialRequest, DonationFinancialServiceImpl, RefundDestinationValidator, RefundReservation/DonationAmounts. Donor request/withdraw, owner approve/reject/release/reject claim, visible actor report issue; all versioned and shared persistent financial guard keyed by user/clan/donation, exact immutable replay body and path, server acknowledgement then reload, no auto replay. VND and destination validation; reservation distinct from completed. No proof/transfer confirmation yet. CI pending.

- Donation proof + manual bank review/refund recording: BE DonationProofController/Request/ServiceImpl, DonationFinancialRequest/ServiceImpl. PrivatePhoto MIME signatures and 5 MiB, signed origin/method/expiry/headers checked, no auth header on storage PUT; reserve→upload→finalize, same ticket explicit retry, unknown reserve does not allocate another in dialog, verified proof scoped by purpose/refund ID. Owner CONFIRM_RECEIPT and RECORD_REFUND include bank reference/time/proof and version(s), donor receipts. No transfer execution or optimistic success. Download only freshly authorized signed GET from verified upload; BE does not expose proof list here. CI pending.

- Finance owner management: added scoped repository, budget models, owner-only navigation and versioned/idempotent commands against EventFinanceController. UI and verification continue below. No transfer is executed by the app.

- Event overview counts 400-day upcoming, 12-calendar-month memorial, current month noncancelled, owner drafts and past published. Cards open exactly counted lists; no partial-page totals. Event creator ID and permitted member generation/birth/death use BE DTOs.

- Event media: scoped owner reserve→signed PUT→finalize, paged read and download, versioned detach and reattach last detached image; no library fallback. JPG/PNG/WebP <=20 MiB per ImageUploadPolicy. Uncertain known ticket retry in screen only. Real storage acceptance requires configured storage origin and integration test.

- Goong preview uses pinned official Goong JS 1.0.9 in Android/iOS WebView with separate runtime client Maptiles configuration and consent, no REST key, no auth bridge or arbitrary navigation. Maptiles access/WebGL must be verified with the project's key; Google Maps retained. Official docs https://document.goong.io/tutorial-API-key.html and https://document.goong.io/tutorial-Javascript-Api.html.

- Finance owner management now includes plan lifecycle, cash receipts and expense lifecycle, record payment/refund/return and settle with BE version, persistent command guard and private proof upload. Proof picker currently supports images only (PDF not implemented); finance proof dialog does not persist an upload ticket after exit. Goong and signed storage require environment configuration; real device/WebGL/BE verification and screenshots not available here.
- CI 47424696488 (825d0c3): dependency resolution and strict format PASS, analyze failed on 26 curly-braces lints only. Fixed in 257cf75. CI 47425072039: dependency resolution, strict format, analyze, all unit/widget tests PASS; Gradle/APK/upload still pending at this check. Restore original strict workflow from main; no diagnostic export step remains. Main compared at 5e92436, branch ahead 36, behind 0. Do not report APK or merge success until verified. No Web/BE writes or production financial transactions.

## Hoàn thiện địa điểm — 2026-12-05 (phần 5.1)
- Nhánh codex/mobile-dashboard-events-donations: base main f576ab0, head cũ f6aceb3 là ancestor. BE bf61ff7: LocationController, UpdateLocationRequest, LocationServiceImpl, GoongMapsController xác nhận PATCH null cả latitude/longitude để bỏ ghim; repository Mobile đã gửi đủ hai field. Web repo trả 404, chưa đối chiếu giao diện Web hiện tại.
- Form chung thêm/sửa địa điểm dùng GoongMapPreview từ tọa độ hợp lệ, cập nhật theo dữ liệu tìm kiếm/nhập tay, key theo cặp tọa độ để bỏ WebView/response cũ. Giữ xác nhận chia sẻ tọa độ cho mỗi vị trí mới, client Maptiles key và không gửi Bearer. Bỏ ghim xóa cả hai tọa độ, không xóa địa chỉ. Thêm widget regression cho tọa độ ban đầu, tìm kiếm, nhập tay, invalid và lưu null.
- Terminal không truy cập GitHub trực tiếp, không có Flutter SDK/emulator/BE test; chưa chạy format/analyze/test/build hoặc xác minh marker thật. CI strict giữ nguyên. Các nhóm 1–4, 5.2 và 6 chưa triển khai trong đợt này. Không sửa Web/BE/main, không tạo PR.

- CI 47469316982: pub get PASS; strict dart format FAIL (place_form.dart, place_form_preview_test.dart), analyze/test/build skipped. Refactored preview helper to keep original form indentation, simplified test, guarded stale search/resolve on inactive controller. Chưa có kết quả CI commit sửa; giữ workflow strict nguyên bản.


## Tiếp tục hoàn thiện thu chi/sự kiện — 2026-12-05
- Base dbd3f8e: CI 47469526537 đã thành công toàn bộ pub get, format, analyze, test, APK debug và artifact. Giữ nguyên hai commit bản đồ trước đó.
- Đối chiếu BE bf61ff74647b62a74471c9c7abc3f58fc81ab722. Web dbao3175/VietLineage---FrontEnd trả 404 khi đọc: cần cung cấp CashReceipt, ExpenseDetail, ProofFiles, ReportTab, FinanceBooks, SourceTable, BudgetTable, SettlementPanel, PlanTab, EventTimeline, RefundDialog, màn Sandbox payment/refund, cùng repository/query/model/schema tương ứng trong backend-event-finance, backend-donations, backend-events. Không xác nhận giao diện giống Web.
- Chi tiết phiếu thu/khoản chi nối GET riêng, kiểm scope; owner thao tác từ bản ghi đọc mới. Minh chứng dùng signed GET mới, không mang Bearer ra storage. Finance proof hỗ trợ ảnh/PDF tối đa 5 MiB, file_selector 1.0.3; giữ fingerprint/ticket/PUT/READY trong vòng đời repository, không tự reserve lại khi kết quả chưa rõ. Chưa persist trạng thái upload qua khởi động lại.
- Báo cáo budgetItems dùng số từ BE; sổ contributions/entries/history owner-only, phân trang, mở chi tiết. Panel đóng thu/quyết toán đọc đủ trang, kiểm khoản dở và điều hướng; BE quyết định cuối cùng. Không tự đóng đợt hay chuyển tiền. PATCH tiến độ sử dụng version của item và idempotency key, giữ lựa chọn khi xung đột. Timeline dùng event/plan nhìn thấy được, ngày giờ VN, không suy diễn đã diễn ra.
- Lịch sử hoàn dùng financial entries REFUND_TRANSFER/SANDBOX_REFUND theo refundRequestId. DTO history không trả reference/proofId; Sandbox refund trả transferCode/status/amount nhưng không có timestamp riêng. Sandbox chỉ mở khi Bank Hub xác nhận enabled+SANDBOX và plan liên kết nếu có cũng SANDBOX. Bank Hub owner-only; DonationResponse/Instructions thiếu environment. Không gọi endpoint Sandbox khi LIVE hoặc chưa xác nhận môi trường; donor thường bị khóa vì thiếu preflight không phải Sandbox. Owner-as-donor thanh toán; owner hoàn tiền. Có guard, xác nhận chủ động, đọc lại kết quả.
- Code/test fixture mới chưa xác nhận chạy ở thời điểm ghi này. Không có Flutter local, thiết bị hoặc BE test credentials. CI strict gate giữ nguyên; thêm tạm diagnostic sau failure để thu chính xác output formatter/lockfile/analyzer/test, sẽ bỏ khi sửa xong. Không sửa BE/Web/main/PR.

- CI 47471933486: pub get thành công; strict format thất bại; diagnostic analyzer báo 2 lỗi kiểu interface và 6 lint, diagnostic test có lỗi compile. Commit sửa dùng output dart format và pubspec.lock thực tế từ runner, bổ sung ép kiểu sau kiểm tra interface và 6 lint, bỏ diagnostic tạm, phục hồi workflow gốc. CI commit sửa cần chạy lại đầy đủ trước nghiệm thu.

- CI 47472227359: pub get thành công, strict format còn đúng 1 file ở dòng const Text của lịch sử hoàn tiền; analyzer/test/build chưa chạy. Sửa dòng này và bổ sung fixture kiểm điều kiện CLOSE/SETTLE trong cùng commit. Không thay workflow; cần xác nhận CI tiếp theo.

- CI 47472414029 còn format ở fixture finance_settlement_test.dart (một dòng expect dài); file màn hoàn tiền đã sạch format. Rút ngắn câu lệnh và kiểm thêm open campaign chặn SETTLE. CI tiếp theo vẫn giữ gate gốc.

## QA regression fixes — 2026-12-05
- Base 5310f31 đã pass strict format/analyze/unit-widget test trên CI 47472578777; giữ toàn bộ 6 nhóm. QA xác nhận 110 test trên 0cddfcb. GET sandbox-payments donor-only là capability (enabled && environment SANDBOX), không phụ thuộc quyền Bank Hub. Refund simulator vẫn owner-only và preflight môi trường. GET refund attempts đọc lịch sử owner-only, kể cả sau đổi môi trường, để ngăn release/record trong lúc attempt chưa CONFIRMED; không POST Sandbox trong LIVE.
- Manual financial operation: DONATION_STATE_CONFLICT là definite rejection (không clear generic 409); clear exact guard slot và refetch. Modal Sandbox đọc lại donation/refund đúng id, cập nhật outstanding, so version trước new write; chỉ replay body/key cũ khi người dùng yêu cầu và kết quả chưa rõ. Sổ contributions chống trùng bằng (resourceType,id), entries/history bằng id; refresh reset và giữ page.last.
- Test fixture regression mới, CI chưa xác nhận cho commit này lúc ghi. Web/BE thật/thiết bị chưa nghiệm thu; không đổi BE/Web/main/PR.

## QA follow-up — proof recovery and async refresh (2026-12-05)
- Base a19b5c6, CI #140 pub get PASS, strict format FAIL in 3 files; analyze/test/APK skipped. Corrected format candidates by inspection; no local SDK. Keep all six groups and strict workflow unchanged.
- Sandbox Check/error retry, finance detail and settlement reload, refund history retry, event overview retry/return use void setState blocks. Added gesture regression fixtures for all five surfaces.
- Finance proof: retain same target/version/fingerprint/ticket for ambiguous reserve, finalize timeout, generic 409 and VERIFYING. Explicit FINANCIAL_PROOF_MISMATCH 409 or scoped FAILED result permits user-initiated replacement; known ticket expiry only permits replacement if finalize never attempted. A new pick explicitly requests restart; READY and uncertain tickets reject it. BE bf61ff7: seal mismatch and fail lease handling verified. No automatic reserve on unknown outcome, no signed URL logging. Added fixture tests for mismatch, expiry, timeout/VERIFYING and reserve uncertainty. In-memory recovery scope unchanged; real storage and device testing pending.

## Final QA normalization — 2026-12-05
- QA on 7e626c5: functional fixes and independent Sandbox Check gesture passed. Initial full suite 132 PASS / 1 FAIL (refund-history gesture tapped before scroll settled). QA added pumpAndSettle after ensureVisible before tap; all five gesture tests and full suite 133/133 PASS locally, Android debug APK build PASS (QA-reported, not independently run here).
- CI #141 (Flutter 3.29.3 / Dart 3.7.2) failed strict format only, 9 files; later steps skipped. Applied QA-supplied qa-format-normalized.patch exactly to 7e626c5, 9 files +43/-45, including the single test-helper line. No application behavior changes; strict workflow unchanged. Final pushed CI and Android fixture rerun still pending at commit time; do not claim final acceptance yet. All six groups preserved; no BE/Web/main/PR changes.

## Sửa theo review Mobile — 2026-12-06

- Nhánh fix/mobile-review, base a289143. Đã sửa tiêu đề và tải lại Phục hồi ảnh AI, thông báo ảnh album không khả dụng, tối ưu ảnh lúc chọn và báo lỗi quyền thư viện, tìm thông báo tiếng Việt không dấu, nút xóa tìm kiếm, bố cục Phản ánh và album. Bỏ hai màn mock và test tương ứng. Đã xuất logo PNG trong suốt, bỏ gói tài nguyên website khỏi APK, khóa dọc, ẩn bàn phím khi chạm ngoài và khai báo Android URL queries.
- Đối chiếu BE 21889c2 và Web f8f73b9. Thêm ảnh vẫn dành cho thành viên đang hoạt động và chủ họ theo MediaAssetServiceImpl. Tạo album trên Mobile chỉ hiển thị sau khi API đọc danh sách thành viên xác nhận chủ họ. BE cũng cho quản trị viên/quản lý đang hoạt động, nhưng thiếu API đọc capability tương ứng. Cần BE cung cấp capability nếu muốn Mobile hiện nút cho hai nhóm này. Giữ cấu hình MinIO theo docs/api-contract.md.
- Flutter 3.29.3 / Dart 3.7.2: format 29 file Dart thay đổi đạt, flutter analyze sạch, 143/143 test đạt, APK debug build thành công. Kiểm tra format toàn bộ lib/test vẫn báo 26 file ngoài phạm vi. Chưa thử live emulator/BE/MinIO vì adb chưa có thiết bị và chưa thấy dịch vụ demo trên cổng 18080/19000. Chưa commit/push.

## Premium Heritage UI — 2026-12-06
- New isolated branch codex/mobile-premium-ui from main 9ec579f. Reviewed all 10 supplied mockups and Web tokens.css (yakimo123/VietLineage---FrontEnd). Reused bundled resources; no mockup as background or invented domain data.
- Initial visual pass: adaptive home bento/temple gradient, shared card/input radius and navigation theme, login photo/form spacing, clan header/banyan avatar, genealogy header, event date/calendar/detail styling, donation/finance amount emphasis, library cover placeholder and profile card. Existing routes, controllers, permissions and financial calculations untouched. See docs/mobile-premium-ui.md for exact scope and remaining work.
- New heritage_bento_test.dart not yet run. No local Flutter/Dart SDK, emulator or direct Git access; GitHub connector pushed changes. CI for 7e518b0 queued at check; strict workflow unchanged. Format/analyze/full tests/APK/device smoke, responsive review and screenshots pending. Not ready for merge; further per-screen refinements, secondary layouts and animation remain. No main push, PR, merge or BE/Web changes.

## Premium Heritage UI — second visual pass, 2026-12-06
- Continued from d7e2f5e on codex/mobile-premium-ui. Rebuilt home hero/greeting/current-clan layout and equal-height feature tiles, rounded navigation, login brand/photo/form, clan cards, genealogy header, events/calendar/detail/cards, recorded donation emphasis/progress, finance headers, adaptive paged albums, profile cover/avatar/logout. Shared HeritageHero, HeritageBrand, HeritageSectionTitle; existing assets and real data only.
- Kept four existing tabs, routes, controllers, API, payment logic, permissions and financial formulas. No mock graph/stats/attendance or new account features. Added responsive album paging widget test. See docs/mobile-premium-ui.md.
- Initial strict CI 47549261857 failed format; separate read-only diagnostic 47550920995 (Flutter 3.29.3) provided exact formatting diff for five changed UI files, applied and temporary diagnostic removed. Original workflow unchanged; CI 47551065339 on 341fb47 in progress at check. No local Flutter SDK/emulator, no device screenshots or final acceptance yet. Further mockup-specific refinements and secondary screens outstanding. No main push, PR, merge, BE/Web changes.

## Donation / finance UI polish — 06/12/2026

- Reorganized owner management into a full-width create-campaign CTA and responsive paired actions; moved summary above management and kept campaign/personal filters separate.
- Added explicit MoneyDirection display semantics across donation receipts, bank credit/debit, finance reports and paid/confirmed records; income green, outflow red, pending/unknown neutral, net values by sign. No calculation or permission changes.
- Redesigned donation notification inbox with unread summary, date and status cards, and unchanged refresh/mark-read/resolve flow.
- Added donation_premium_ui_test.dart. Diagnostic CI 47552616161 (Flutter 3.29.3) passed pub get, analyze and focused tests (donation premium UI, heritage bento, paged grid). Applied exact formatter patch to seven files; removed temporary diagnostic workflow at 11cf257. Full strict CI and APK/device review are still pending. No main push, PR, merge, BE/Web changes.

## Phần của Duy: tài khoản, tham gia dòng họ, cây gia phả — 2026-12-05
- Phong giao cho Duy 2 nhóm: (1) tài khoản và tham gia dòng họ, (2) cây gia phả. Phong làm sự kiện và đóng góp.
  - Kế hoạch: `mobile_implementation_plan_duy.md` (thư mục brain của Antigravity trên máy Duy).
  - Gemini làm 9/10 bước rồi hết lượt. Claude Code làm bước cuối: kiểm như CI và ghi bàn giao.
- Nhánh `feat/mobile-auth-clan`, tách từ main `45a8f4a`. **Chưa commit.** Cả 2 nhóm nằm chung một bộ thay đổi: 20 tệp sửa, khoảng 34 tệp hoặc thư mục mới. Kế hoạch gốc tách 2 nhánh `feat/mobile-auth-clan` và `feat/mobile-genealogy`; Duy chọn cách commit.
- Phạm vi code. Chưa thử trên máy thật hay emulator với BE.
  - Nhóm 1:
    - Đăng ký và xác minh email OTP (gửi lại mã sau 60 giây).
    - Quên mật khẩu 3 bước; đổi mật khẩu thì xóa phiên.
    - Sửa hồ sơ và ảnh đại diện (PUT lên storage không kèm Bearer); xác minh số điện thoại, BE trả 503 thì báo dễ hiểu.
    - Lời mời của tôi, tra mã mời, nhận hoặc từ chối lời mời. (Tạo dòng họ đã gỡ ngày 06/12.)
    - Chưa làm Google Sign-In native: chờ Web Client ID và SHA-1.
  - Nhóm 2:
    - Cây tương tác: sơ đồ `InteractiveViewer` và danh sách theo đời.
    - Tìm thành viên có hoặc không dấu.
    - Chi tiết hồ sơ (chỉ xem): gia đình, tư liệu.
    - Tra xưng hô.
    - Thêm/sửa hồ sơ, thêm quan hệ, chia sẻ hồ sơ: đã gỡ ngày 06/12 (xem mục 06/12 bên dưới).
- Hợp đồng API: đã đối chiếu route với BE `bf61ff7`. Khớp: AuthController, UserController, PhoneVerificationController, InvitationController, FamilyMemberController (chỉ còn GET), FamilyGraphController, FamilyMemberSearchController, KinshipController, SourceEvidenceController. Từ 06/12 mobile không gọi FamilyRelationshipController, ProfileShareController và `POST /clans` nữa.
  - `GET /invitations/me` chỉ có từ BE `3423481` (05/12), Docker `44effb8` chưa có.
  - Màn tham gia dòng họ báo lỗi danh sách lời mời riêng (`listError`), ô nhập mã vẫn dùng được.
- Claude Code sửa:
  - Chạy `dart format` 8 tệp: `member_form_controller`, `member_search_controller`, `tree_graph_controller`, `tree_layout_engine`, `add_relationship_sheet`, `member_evidence_tab`, `member_quick_sheet`, `test/auth/register_forgot_screens_test`. Không đổi logic.
  - Màn tra xưng hô: dấu "•" chuyển vào `AppStrings.kinshipMissingFact`.
- Kiểm thật trên máy Duy (Flutter 3.44.1 / Dart 3.12.1; CI dùng 3.29.3 / Dart 3.7.2):
  - Strict format: 248 tệp Dart đổi so với `481b4ad` đều PASS. Language version của package là 3.5, nên cả hai bản Dart dùng cùng kiểu định dạng cũ.
  - `flutter analyze`: 0 vấn đề trong code mới. Còn 6 info `deprecated_member_use` ở finance và feedback; chỉ Flutter 3.44 báo, 3.29.3 không có các deprecation này.
  - `flutter test`: 149/149 PASS (15 test mới trong `test/auth`, `test/genealogy`).
  - `flutter build bundle --debug`: PASS.
  - `flutter build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:18080` (cùng lệnh với CI): PASS, ra `build/app/outputs/flutter-apk/app-debug.apk` 162 MB; `assembleDebug` mất 207 giây. Gradle chạy bằng JDK 21 của Android Studio, CI dùng JDK 17.
    - Duy cho tải Gradle 8.10.2. Lần build đầu còn tải AGP 8.7.0 và tự cài NDK 27.0.12077973 vào Android SDK.
    - Flutter 3.44 tự thêm `android.builtInKotlin=false` và `android.newDsl=false` vào `android/gradle.properties` mỗi lần build. Đã trả tệp về như cũ; không commit hai dòng này.
    - Cảnh báo không chặn build, chỉ Flutter 3.44 báo: sắp bỏ hỗ trợ Gradle 8.10.2 (cần từ 8.14), AGP 8.7.0 và Kotlin 2.0.0 (cần từ 2.2.20); `webview_flutter_android` còn dùng Kotlin Gradle Plugin.
  - Code mới không dùng API ra sau 3.29: `initialValue` của DropdownButtonFormField, `RadioGroup`, `activeThumbColor`, `Expansible`, `translateByDouble`, `Superellipse`, `sendAnnouncement`.
- Chưa chạy / blocker:
  - Chưa có CI GitHub vì chưa push. APK ở máy build bằng Flutter 3.44.1, nên vẫn cần CI 3.29.3 xác nhận.
  - Chưa cài APK lên emulator hay điện thoại.
  - Chưa smoke test với BE.
  - `pubspec.lock` bị đổi chỉ do pub get bằng Flutter 3.44 (gói pin theo SDK). Không commit tệp này.
- Bước tiếp theo:
  1. Duy chọn commit thành 2 nhánh như kế hoạch, hay 1 nhánh. Commit, push `feat/**` để CI 3.29.3 chạy format, analyze, test, APK.
  2. Smoke test trên emulator với BE có `/invitations/me` (từ `3423481` trở lên).
  3. Làm Google Sign-In khi nhóm có Web Client ID và SHA-1.

### 06/12: chốt phạm vi mobile, gỡ 4 phần, thêm test (Claude Code)
- Duy và Phong chốt qua Zalo ngày 06/12: mobile cho thành viên và khách, chỉ xem, tra cứu, tham gia. Form tạo/sửa/duyệt nặng để trên web.
- Đã gỡ hẳn (UI, route, controller, hàm repository, model, endpoint, chuỗi, validator và phần test liên quan):
  - Form thêm/sửa thành viên: `MemberFormScreen`, `MemberFormController`, route `members/new` và `members/:memberId/edit`.
  - Thêm quan hệ: `AddRelationshipSheet`, `TreeGraphController.addRelationship`, `POST /family-trees/{id}/relationships`.
  - Tạo dòng họ mới: thẻ tạo trên màn tham gia, `createClan`, `CreateClanInput`, `POST /clans`. Nhãn "Tham gia / Tạo dòng họ" đổi thành "Tham gia dòng họ" (`AppStrings.joinClan`).
  - Chia sẻ hồ sơ công khai: `ProfileShareSheet`, `/members/{id}/profile-share`, `ApiConfig.webOrigin`.
  - Menu ở màn cây chỉ còn "Thử lại", nên đổi thành nút `IconButton` (`AppAssets.refreshIcon`).
  - Bản sao trước khi gỡ: `CAP/VietLineageMB-WIP-2026-12-06-truoc-go-pham-vi` (lib, test, docs, memory.md, git status lúc sao lưu).
- Lỗi tìm thấy và đã sửa. Mỗi lỗi có test, test đỏ khi bỏ phần sửa:
  - A. Nhận lời mời rồi quay về danh sách dòng họ, không thấy dòng họ vừa vào. Trang `/clans` sống suốt dưới màn tham gia và workspace, nên `PagedController` không tải lại. `ClanScreen` giờ tải lại mỗi lần được hiện lại.
  - B. Đổi mật khẩu mà nhập sai mật khẩu hiện tại thì hiện "Thông tin đăng nhập không đúng hoặc phiên đã hết hạn.". BE trả 401 kèm `errorCode` `UNAUTHORIZED`; giờ báo "Mật khẩu hiện tại chưa đúng." và giữ phiên. 401 không có errorCode (token hết hạn) vẫn giữ câu cũ.
  - C. Xác minh SĐT xong, hồ sơ hiện số đang gõ trong ô thay vì số đã nhận mã, trong khi BE gắn số đã gửi mã. `ProfileController` giờ nhớ số đã gửi mã; `verifyPhoneOtp(code)` bỏ tham số số điện thoại.
  - D. Xác minh SĐT xong, hồ sơ hiện số như người dùng gõ (`0912345678`); mở lại app mới thấy dạng BE lưu (`+84912345678`). BE `44effb8` (`PhoneVerificationController.verifyOtp`) trả `ApiResponse<Void>`, không kèm hồ sơ. Giờ app đọc lại `GET /users/me` (`AccountRepository.fetchAccount`) sau khi xác minh. Đọc lại lỗi thì vẫn báo thành công và hiện số đã nhận mã (cách sửa C).
- Test mới, 12 test:
  - `test/account/profile_edit_password_test.dart` (8):
    - Sửa tên thì AuthController và màn hồ sơ cập nhật theo.
    - Sai mật khẩu hiện tại (401) báo rõ, không đăng xuất, không gửi lại.
    - 401 khác vẫn báo câu phiên.
    - Xác minh SĐT xong hiện số như BE lưu (`+84…`).
    - Đọc lại hồ sơ lỗi thì hiện số đã nhận mã, dù ô số đã bị sửa sau khi gửi.
    - `fetchAccount` đọc đúng `GET /users/me`.
    - Ảnh đại diện PUT lên URL ký sẵn, không kèm Bearer.
    - Từ chối vé upload đòi header Authorization.
  - `test/clans/join_clan_flow_test.dart` (4):
    - Nhận lời mời thì mở dòng họ đó, danh sách tải lại.
    - Từ chối lời mời.
    - Tra mã lỗi 404/403/409 qua repository thật.
    - `GET /invitations/me` lỗi thì ô nhập mã vẫn dùng được (`listError` tách khỏi `actionError`).
  - `test/support/stub_api.dart`: ApiClient đã đăng nhập, mọi request trả lời bằng interceptor.
  - Sửa test cũ: `auth_flow_repository_test` thêm 403, 409 cho tra mã, nhận, từ chối và bỏ phần tạo dòng họ; `genealogy_repository_test`, `genealogy_screens_test` bỏ phần form, chia sẻ, quan hệ; `FakeAccountRepo` (trong `register_forgot_screens_test`) thêm `fetchAccount`.
  - Widget test có Dio thật: không `await` lời gọi Dio ngay trong thân `testWidgets` (treo tới hết giờ). Bấm nút rồi `pumpAndSettle`.
- Kiểm thật trên máy Duy (Flutter 3.44.1):
  - Strict format 64 tệp Dart đổi: PASS.
  - `flutter analyze`: chỉ còn 6 info `deprecated_member_use` đã biết.
  - `flutter test`: 161/161 PASS (149 cũ + 12 mới).
  - Phá thử từng logic được test, 13 lần: mỗi lần đúng test tương ứng đỏ. Tệp được trả lại và so bằng `cmp`.
  - Build APK debug bằng lệnh của CI: PASS, không tải gì (lần cuối sau sửa D: 16 giây). APK không còn `MemberFormScreen`, `AddRelationshipSheet`, `ProfileShareSheet`, `createClan`. `android/gradle.properties` đã trả về sau mỗi lần build.
- Chưa kiểm:
  - Chọn ảnh thật bằng `image_picker` trên màn sửa hồ sơ.
  - Chưa chạy emulator hay BE thật, chưa có CI 3.29.3.
  - Tài khoản bị khoá mà đổi mật khẩu cũng nhận 401 `UNAUTHORIZED`, nên cũng thấy "Mật khẩu hiện tại chưa đúng." (giống web).

### 06/12: ghép lên main, xem trên emulator, chia commit (Claude Code)
- Ghép lên `main` `57a3a6a` (PR #15 của Phong làm lại giao diện). 4 tệp đụng nhau: `login_screen`, `profile_screen`, `family_trees_screen`, `memory.md`. Giữ giao diện của Phong, gắn chức năng của Duy (thông báo sau đổi mật khẩu/xác minh email, ảnh đại diện, các mục hồ sơ, mở cây). Bỏ một dòng `refreshIcon` bị trùng trong `AppAssets`.
- Xem tận mắt trên emulator Pixel 6a với Docker BE `44effb8`, chỉ đọc (đăng nhập, đăng xuất, tìm, tra xưng hô là GET): đăng nhập, đăng ký, quên mật khẩu, chọn dòng họ, tham gia dòng họ, hồ sơ và 3 màn con, danh sách cây, sơ đồ, theo đời, tổ tiên, chi tiết thành viên, tư liệu, tìm thành viên, tra xưng hô.
- Lỗi thấy khi xem và đã sửa:
  - E. Chi tiết thành viên: chữ tab đang chọn cùng màu nền thanh tiêu đề (xanh `#012D1D`) nên không thấy. TabBar giờ chữ trắng, gạch vàng.
  - F. Chip "Tổ tiên", "Hậu duệ" và độ sâu bấm không có tác dụng khi chưa chọn người trung tâm: BE chỉ lọc quanh `focusMemberId`, không có thì trả cả cây. Giờ khóa các chip đó kèm câu gợi ý, bỏ người trung tâm thì về "Toàn gia đình" (giống web `ApiTreePage`).
  - G. Tra xưng hô lặp chữ khi BE trả mô tả trùng danh xưng ("cha" rồi "cha"): chỉ hiện mô tả khi khác danh xưng.
  - H. Nhỏ: chip chế độ xem có vòng xám (dấu tích đè lên biểu tượng); "↔" hiện thành emoji, đổi thành "Đổi vai A và B"; nút làm mới ở màn cây ghi "Làm mới" thay vì "Thử lại"; câu báo nút Google bỏ chữ kỹ thuật (SHA-1, Web Client ID), ghi "đang hoàn thiện".
- Test mới trong `test/genealogy/genealogy_screens_test.dart` (3): màu chữ tab, chip lọc chờ người trung tâm, không lặp mô tả xưng hô. Cả 3 đỏ trên bản cũ, xanh sau khi sửa.
- Kiểm thật (Flutter 3.44.1): strict format 64 tệp PASS; `flutter analyze` chỉ còn 6 info đã biết; `flutter test` 181/181 PASS; build APK debug bằng lệnh CI PASS, cài lên emulator xem lại các chỗ đã sửa.
- CI GitHub (Flutter 3.29.3) đã chạy đạt trên đúng phần code này: định dạng, analyze, test, build APK debug.
- Chưa kiểm:
  - Gửi đăng ký, mã OTP, nhận lời mời, lưu hồ sơ trên BE thật (đều ghi dữ liệu); đã có widget test.
  - Danh sách "Lời mời dành cho bạn": Docker `44effb8` chưa có `GET /invitations/me` nên báo lỗi kèm nút thử lại, ô nhập mã vẫn dùng được. BE `main` `96fc04a` đã có API này.
- Có sẵn từ trước, không thuộc phần này: logo `assets/brand/stitch-logo.png` là ảnh 24-bit có nền ô caro in sẵn (không có kênh trong suốt), web dùng đúng tệp đó. Cần ảnh logo nền trong suốt.
- Commit: nhánh `feat/mobile-account-clan-tree` cắt từ `main` `57a3a6a`, 88 commit theo từng bước (dữ liệu, controller, màn hình, nối router, test, sửa lỗi sau khi xem trên emulator, bàn giao); commit cuối có code giống hệt bản đã qua CI và đã kiểm lại analyze, test, định dạng. Nhánh cũ `feat/mobile-account-family-tree` (11 commit, cùng nội dung) chờ Duy cho xóa. Không commit `pubspec.lock` và 2 dòng Flutter 3.44 tự thêm vào `android/gradle.properties`.
- Bước tiếp theo:
  1. Merge PR bằng "Create a merge commit" (không squash) để giữ từng commit.
  2. Cập nhật Docker BE lên bản có `/invitations/me` rồi thử nhận lời mời bằng tài khoản thử.
  3. Làm Google Sign-In khi nhóm có Web Client ID và SHA-1.

## Tích hợp main vào bản sửa review — 2026-12-07
- Nhánh fix/mobile-review, origin/main tại 446665e. Đã xử lý 11 tệp xung đột. Giữ deep link và điều hướng của main, trung tâm yêu cầu, nhóm/lọc thông báo theo dòng họ và lưới thích ứng. Giữ kiểm tra quyền AI, tìm kiếm có nút xóa, lọc đã đọc, làm mới hạn mức và xem ảnh album. APK vẫn chứa ảnh cây đa vì main dùng ảnh này.
- Flutter 3.29.3: kiểm tra format theo phạm vi CI (282 tệp) đạt, analyze sạch, 203/203 test đạt, APK debug build thành công. Chưa kiểm thử trực tiếp trên thiết bị và BE. Kết quả tích hợp đã stage, chờ merge commit và push.

## Đồng bộ main sau khi thêm tính năng gói dịch vụ — 2026-12-07
- Tích hợp origin/main 9f79a1a trên fix/mobile-review. Xử lý một xung đột tại HomeScreen: giữ lối vào Gói dịch vụ và chỉ hiện Phục hồi ảnh AI khi backend xác nhận quyền.
- Sửa lint fixture subscription bằng bản sao dữ liệu và chọn đúng vùng cuộn trong test ngày của chiến dịch. Flutter 3.29.3: analyzer sạch, 215/215 test đạt và APK debug build thành công. Chưa smoke test trên thiết bị với BE.

### 06/12 (đêm): Nâng cấp Cây gia phả chuẩn Web + hoàn thiện UX/Auth nhóm 1 & 2 trên nền `origin/main` (`446665e`)
- Cắt nhánh sạch `feat/duy-web-tree-and-polish` trực tiếp từ `origin/main` (`446665e`, giữ nguyên 100% PR #19 và PR #20 của nhóm: `RequestCenter`, `FeedbackTarget`, `EventInbox`, `NativeGoogleIdentityProvider`, `google_login_test.dart`, v.v.). Bản lưu tạm trước khi ghép giữ nguyên tại nhánh cục bộ `backup/duy-work-2026-12-06` (`c100b21`).
- Cây gia phả chuẩn Web (`VietLineage---FrontEnd` `family-layout.ts` + `generations.ts` + `ApiFamilyCanvas.tsx`):
  - `lib/domain/genealogy/tree_layout_engine.dart`: gom cặp vợ chồng (`CoupleUnit`), xếp tầng theo đời chuẩn hóa, tách nhánh trái/phải cân đối, tạo thẻ tham chiếu (`ReferenceCard`) cho thành viên xuất hiện ở nhiều hôn nhân/nhánh phụ, tính đường nối orthogonal sạch (huyết thống nét liền, con nuôi nét đứt, hôn nhân hai nét vàng + biểu tượng tim/tim vỡ, đồng phụ huynh nét chấm + vòng tròn).
  - `lib/presentation/genealogy/widgets/family_graph_canvas.dart`: nền chấm bi giấy dó `#F5F0E6`, thẻ `204×104` có avatar chữ cái đầu theo giới tính (nam `#DDE6D9`, nữ `#F1E2D6`), chấm trạng thái sống/đã mất, viền xanh `#012D1D` + hào quang vàng `#C6922E` cho người trung tâm và người liên quan, nhấn thẻ tham chiếu cuộn về thẻ chính, camera mở mặc định ở tỉ lệ dễ đọc (`initialTreeScale`), cụm nút góc phải giữ đủ 4 thao tác: phóng to, thu nhỏ, căn giữa (`resetZoomTooltip`), xem toàn bộ sơ đồ (`graphFitAll`, `minScale: 0.15`).
  - `lib/presentation/genealogy/screens/family_tree_graph_screen.dart`: giữ nguyên `requests` và các nút phản ánh/đề xuất từ PR #20 trên `MemberQuickSheet`; thêm tiêu đề 2 dòng cho tên cây dài, dải chú thích đóng/mở `_CollapsibleTreeLegend`, và `RefreshIndicator` ở chế độ xem theo đời.
- Hoàn thiện Nhóm 2 (Gia phả & Thành viên):
  - `family_tree.dart` + `family_tree_mapper.dart` + `kinship_controller.dart`: đọc `kinshipVocabulary` và `kinshipJuniorAddress` từ cây để Tra cứu xưng hô tự chọn đúng vùng miền mặc định của cây.
  - `family_member_detail.dart` + `member_detail_screen.dart` + `member_evidence_tab.dart`: giữ nguyên nút phản ánh/đề xuất của PR #20; hiển thị đúng nhãn `Năm sinh` / `Năm mất` khi chỉ có năm, dòng thông tin ngang gọn (tự xếp dọc khi `textScale > 1.3`), ảnh đại diện fallback biểu tượng khi lỗi mạng, kéo làm mới và bọc `try/catch` mở liên kết tư liệu.
  - `member_search_screen.dart`, `member_picker_sheet.dart`, `generation_directory_view.dart`: thêm nút xóa nhanh ô tìm kiếm, chạm ngoài để ẩn bàn phím và `AlwaysScrollableScrollPhysics`.
- Hoàn thiện Nhóm 1 (Tài khoản, Auth, Hồ sơ & Tham gia dòng họ):
  - `native_google_identity_provider.dart`: đặt mặc định public Web OAuth Client ID của BE (vẫn cho phép ghi đè qua `--dart-define=GOOGLE_CLIENT_ID=...`, kể cả khi file cấu hình mẫu để chuỗi rỗng `""`), phân loại rõ lỗi hủy (`12501`), lỗi mạng (`network_error`) và thiếu đăng ký SHA-1 Android (`ApiException: 10`).
  - `api_config.dart`: khi không truyền `STORAGE_ALLOWED_ORIGINS` (hoặc để rỗng như trong `config/deploy.example.json`), mặc định cho phép kho ký sẵn HTTPS Cloudflare R2 (`*.r2.cloudflarestorage.com` chuẩn 32 ký tự hex), subdomain HTTPS của `giaphaviet.site` khi API trên `giaphaviet.site`, và MinIO loopback cổng `19000` ở bản debug; vẫn chặn mọi domain lạ, `http://` ở bản release và tôn trọng tuyệt đối `STORAGE_ALLOWED_ORIGINS` khi có cấu hình riêng.
  - `login_screen.dart` + `login_form.dart` + `auth_controller.dart` + `rest_auth_repository.dart` + `failure.dart`: thanh trạng thái chữ sáng trên nền xanh `#012D1D`, chạm ngoài ẩn bàn phím, `textInputAction` `next`/`done` + bỏ qua focus nút mắt mật khẩu; tách `_GoogleLinkDialog` thành `StatefulWidget` tự quản lý & `dispose` controller (sửa lỗi dispose controller trong lúc dialog đang đóng trên `origin/main`); map lỗi đăng nhập 403 chưa xác minh email thành nút bấm **"Xác minh email ngay"**.
  - `register_screen.dart`, `verify_email_screen.dart`, `forgot_password_screen.dart`, `edit_profile_screen.dart`, `change_password_screen.dart`, `phone_verify_screen.dart`: giữ nguyên toàn bộ xử lý conflict 409 / xóa OTP khi gửi lại / kiểm tra ảnh 5MB của PR #19; bổ sung nén ảnh đại diện (`2048px`, quality `85`), lọc chỉ số cho OTP 6 số, căn giữa form, fallback avatar lỗi mạng, `next`/`done` và chạm ngoài ẩn bàn phím.
  - `confirm_logout.dart` + `profile_screen.dart` + `clan_screen.dart`: thêm hộp thoại xác nhận trước khi đăng xuất (tránh bấm nhầm).
  - `join_clan_screen.dart`: thêm xác nhận trước khi từ chối lời mời, kéo làm mới, đưa thẻ nhập mã mời lên trên để dùng ngay.
  - `api_client.dart`: giữ nguyên xử lý lỗi storage của PR #19; bổ sung tự làm mới JWT sắp hết hạn (`_expiresSoon`, 60 giây trước `exp`) trước lệnh ghi để tránh lỗi 401 khi thao tác sau 15 phút.
- Kiểm thử (Flutter 3.44.1 / Dart 3.12.1):
  - Strict `dart format --output=none --set-exit-if-changed` trên toàn bộ 40 tệp Dart thay đổi: PASS.
  - `flutter analyze`: 0 lỗi/cảnh báo trong toàn bộ tệp thay đổi (chỉ còn 11 info `deprecated_member_use` sẵn có từ `origin/main` ở `event_inbox`, `feedback`, `finance`).
  - `flutter test --reporter compact`: **220/220 PASS** (gồm toàn bộ test PR #19/#20 + test mới cho layout cây gia phả, tỉ lệ mở cây ban đầu, đăng nhập 403/Google link dialog, xác nhận đăng xuất, avatar lỗi, từ chối lời mời, làm mới token trước khi ghi).
  - Không thay đổi `pubspec.lock` và trả nguyên `android/gradle.properties` sau khi build APK debug; chưa push lên remote, chờ Duy duyệt.

## Giải quyết xung đột fixture khi đồng bộ main — 2026-12-07
- Tích hợp origin/main 3058dc6 trên fix/mobile-review. Giữ nguyên phiên bản hai file test của main: vùng cuộn trong campaign_date_picker_test.dart và các bản sao Map có kiểu tường minh trong subscription_test.dart. Giữ cả hai phần ghi chú trong memory.md.
- Format theo CI kiểm 299 tệp, analyze sạch, 7/7 test tập trung và 235/235 test toàn repo đạt. APK debug build thành công. Chưa kiểm thử trực tiếp trên thiết bị/BE cho lần tích hợp này.


## Notification deep links — 2026-12-07
- Branch feat/donation-notification-deep-links: parse campaign and journal targets, route new campaigns and targeted refunds/issues, keep legacy receipt navigation, and refresh donation unread indicator on workspace bell. No Flutter SDK or BE staging credentials in this connector-only session; Dart formatting, analyzer, unit/widget tests and device/BE checks remain mandatory before PR.

- Added entry from the main inbox to donation notifications and a REST parser regression for mutually exclusive campaign/receipt targets. Initial CI failed only at formatting; diagnostic checkout retry uses full history. No PR created.

## Logo màn đăng nhập — 2026-12-07 (Claude, nhánh `fix/mobile-login-logo`)
- Duy báo logo ở màn đăng nhập mobile khác web.
  - Commit `6e221dc` (06/12) đã thay `assets/brand/stitch-logo.png` bằng ảnh vẽ lại từ `logo.svg`.
  - Việc này trái với ghi chú trong `assets/README.md`: không được thay logo chính.
- Đổi lại thành logo web: `public/assets/stitch-logo.png` của FE, hình cây có các chấm vàng.
  - Tệp web thật ra là JPG có in sẵn nền ô caro xám/trắng.
  - Đã bỏ nền caro, cắt sát hình cây, đặt giữa ô nền kem `#FBF8F1` bo góc, góc trong suốt. Kết quả là PNG 384×384.
  - Code Dart không đổi (`AppAssets.brandLogo`, `BrandHeader`, `HeritageBrand`).
- Kiểm:
  - `test/ui_design_test.dart` 5/5 đạt.
  - `flutter analyze` chỉ còn 11 thông báo info có sẵn.
  - Đã build APK release (`API_BASE_URL=https://api.giaphaviet.site`) và chụp màn đăng nhập trên emulator Pixel_6a: thanh trên cùng hiện đúng logo web.
- Lỗi kéo theo: Duy cài APK lên điện thoại thật thì icon app ngoài màn hình chính có 4 góc đen.
  - Nguyên nhân: icon launcher, icon adaptive và ảnh splash do task Gradle `GenerateBrandResources` (`android/app/build.gradle.kts`) tạo từ `stitch-logo.png` lúc build.
  - Task đó bỏ qua kênh alpha. Góc trong suốt của logo mới lưu là màu đen `(0,0,0,0)`, nên bị giữ thành màu đen đặc.
  - Đã sửa: độ trong suốt của mỗi điểm ảnh nhân thêm alpha gốc. Logo cũ (không có alpha) cho kết quả y như trước.
  - Kiểm: build release lại lúc 15:45 đạt. Icon launcher, icon tròn, foreground và 2 ảnh splash do build sinh ra (`build/app/generated/res/generateReleaseBrandResources`) đã hết góc đen: đã đếm điểm ảnh và xem ảnh. Khung hình cây nằm gọn giữa icon.
  - Không đổi tệp Dart nào, nên không chạy lại analyze/test. Chưa build bản debug.
  - Duy cài lại APK trên điện thoại thật: icon đã ổn.
- Chưa commit, chưa push, chờ Duy. `pubspec.lock` bị Flutter 3.44 sửa khi build: không commit tệp này.

## 2026-12-10 — Mở chi từ thẻ người gốc trên Mobile

- Thêm nút mở và thu gọn dưới thẻ người gốc trong sơ đồ Flutter. Nút này dùng cùng trạng thái với hàng chọn chi. Sau thao tác, sơ đồ chuyển khung nhìn tới người gốc và giữ mức phóng hiện tại.
- Flutter 3.29.3 analyze sạch, 247/247 test đạt, có ca bấm nút trực tiếp trong sơ đồ. APK debug đã cập nhật lên Android Emulator. Với BE Docker `dc75955`, cây Demo Nam có 19 người khi thu gọn, 26 người khi mở Chi trưởng và trở về 19 người khi thu gọn từ thẻ. Chưa commit hoặc push.

## 2026-12-11 — Kiểm tra trước khi commit cây gia phả theo chi

- Nhánh Mobile dùng tên `feat/mobile-branch-tree`, cùng mốc với `origin/main` tại `4d1e5d5` trước khi commit.
- Kiểm tra lại bằng Flutter 3.29.3 và Dart 3.7.2. Formatter đạt 15 tệp, analyze sạch, 247/247 test đạt và Gradle assembleDebug thành công với JDK 17. Commit cục bộ theo yêu cầu.

## 2026-12-16 — Antigravity: hoàn tất Đợt 6 Mobile vòng 8 (P1-19, P1-20, P1-21)

- Làm trong worktree tách riêng `C:/Users/USER/.codex/worktrees/round8-codex/VietLineageMB` cắt từ `origin/main` (`dc2e9e0`, detached HEAD). Giữ nguyên 100% thư mục `CAP/VietLineageMB` (`fix/mobile-copy-review-2026-12-07`, 8 tệp chưa commit từ 07/12). Chưa commit/push.
- **P1-20 (câu chữ kỹ thuật):** `lib/shared_ui/constants/app_strings.dart` viết lại toàn bộ 8 chuỗi lộ `API`, `Backend`, `IN_APP`, `token` (`networkError`, `reminderNote`, `goongConsent`, `bankDisabled`, `bankExternalConfirm`, `refundNotTransfer`, `donationPendingNotice`, `feedbackProposalHistoricalHelp`) sang tiếng Việt tự nhiên.
- **P1-19 (đăng ký trùng email):** `app_strings.dart` đổi `registerConflict` nói rõ email đã có tài khoản (`Email này đã có tài khoản. Hãy đăng nhập, xác minh email hoặc chọn Quên mật khẩu.`); `register_screen.dart` thêm lối `Quên mật khẩu?` ngay cạnh `Xác minh email` khi gặp 409.
- **P1-21 (lỗi quyền sự kiện/quyên góp + bộ bắt lỗi chung):**
  - `api_error.dart` + `api_client.dart`: dùng chung `ApiError.messageForStatus` cho envelope non-2xx để mã `403` luôn báo `AppStrings.forbidden` thay vì câu chung `AppStrings.rejected`.
  - `location_management_controller.dart`, `location_management_screen.dart`, `event_detail_screen.dart`, `events_screen.dart`, `campaign_screen.dart`, `donation_list_screen.dart`, `donation_operations_screen.dart`: phân biệt rõ thiếu quyền (`owner == false` hoặc `ownerError == AppStrings.forbidden` → hiện `AppStrings.forbidden`) với lỗi mạng chưa xác nhận quyền (`permissionUnknown`).
  - `lib/app/app_error_handler.dart` + `lib/main.dart`: cài đặt `installGlobalErrorHandlers()` (`FlutterError.onError`, `PlatformDispatcher.instance.onError`, `ErrorWidget.builder = buildSafeErrorWidget`) hiển thị fallback tiếng Việt an toàn (`AppStrings.unexpectedScreenError`), không lộ stack trace hay token.
- **Kiểm tra (Flutter 3.44.1 / Dart 3.12.1):**
  - `test/round8_mobile_fixes_test.dart`: 6 ca đầu chạy đỏ trên `dc2e9e0` gốc trước khi sửa; sau sửa **8/8 PASS**.
  - `dart format --output=none --set-exit-if-changed` 14 tệp Dart thay đổi/mới: **PASS (0 changed)**.
  - `flutter analyze --no-pub` 14 tệp thay đổi/mới: **No issues found** (toàn repo còn đúng 11 info `deprecated_member_use` sẵn có từ nền khi dùng Flutter 3.44.1).
  - `flutter test --no-pub`: **255 / 255 PASS**. `flutter build apk --debug --no-pub`: **PASS** (`build/app/outputs/flutter-apk/app-debug.apk`). Đã trả `pubspec.lock` về đúng `dc2e9e0`.
- **Chưa kiểm / lưu ý:** chưa thử trên máy ảo/điện thoại thật với BE live; lưu ý CI dùng Flutter 3.29.3 / Dart 3.7.2 nên cần kiểm tra lại `dart format` trên CI khi Claude soát và ghép.

## 2026-12-16 — Claude: soát phần mobile vòng 8, đưa vào `main` qua PR

- Duy yêu cầu: "push mobile lên nhánh mới rồi mở PR đi, merge dô main luôn". Nhánh `fix/mobile-round8-messages`, gốc `dc2e9e0`.
- Đã đọc hết thay đổi của mục trên và đối chiếu với BE `68d00fe`: `isOwner` chỉ trả `false` khi máy chủ báo 403/404, nên mất mạng không bị báo nhầm thành thiếu quyền; 409 ở `/auth/register` luôn là trùng email.
- Sửa thêm một chỗ: `lib/app/app_error_handler.dart` in kèm dấu vết lỗi (stack) của lỗi bất đồng bộ khi chạy bản debug. Trước đó chỉ in tên loại lỗi, rất khó dò. Nội dung lỗi vẫn không in, vì có thể chứa dữ liệu riêng.
- Tấm báo lỗi dự phòng tràn chữ ra ngoài khi phần bị hỏng nằm trong ô thấp (ví dụ hàng cao 72 px). Đã cho nó tự co lại vừa ô; có test ở ba cỡ 48×48, 160×120, 320×72 (đỏ trước khi sửa).
- Thêm `test/permission_messages_test.dart`: màn đợt đóng góp, danh sách, chi tiết khoản và lịch sự kiện phải báo đúng "không có quyền" (403) hay "chưa xác nhận được quyền" (mất mạng). 8/16 ca đỏ trên `dc2e9e0`.
- Màn đăng ký khi trùng email: đã dựng thử ở 320, 360, 411 px với chữ ×1, ×1,3, ×2, hai nút không tràn và không đè nhau.
- Kiểm tra trên máy (Flutter 3.44.1): `dart format` 14 tệp không đổi, `flutter analyze` không có lỗi hay cảnh báo (11 info có sẵn do khác bản Flutter), `flutter test` 272/272.
- Chưa thử trên máy ảo hay điện thoại thật.
