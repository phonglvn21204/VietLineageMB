# Mobile Events — contract và nghiệm thu

FE Web: dbao3175/VietLineage---FrontEnd @ 848586e2479b999704ec094445fc03029cfad945 (src/features/backend-events/repository.ts, model.ts, pages/ApiEventFormPage.tsx, ApiEventDetailPage.tsx, EventSections.tsx, event-facts.ts, clan-context.tsx).
BE: phonglvn21204/VietLineage @ 44effb825d810b9de4e583f7a28c64be4db0b352 (EventController, EventAuthorization, EventReferenceGuard, EventListRequest, AnniversaryController, LocationController, ReminderRuleController, EventNotificationController, ClanMemberSearchController, ClanServiceImpl).
Base branch: codex/mobile-rubric-base @ b5fc89f97cd4c30980432425dc982cb67d1dff76 (PR #1 chưa merge tại thời điểm bắt đầu). Sau khi merge base, so sánh feature với main; không merge tự động.

## Endpoint
| Method | Path sau /api/v1 | Purpose |
|---|---|---|
| GET | /clans/{c}/members?page=0&size=1 | Probe quyền owner theo FE |
| GET | /clans/{c}/events?from=...&to=...&page=...&size=100 | Khoảng tháng, overlap, filter type/status |
| GET | /clans/{c}/events/{e} | Chi tiết |
| POST | /clans/{c}/events | Tạo nháp |
| PATCH | /clans/{c}/events/{e} | Sửa, expectedVersion |
| POST | /clans/{c}/events/{e}/publish | Công bố, expectedVersion |
| GET | /clans/{c}/family-members?q=...&page=...&size=20 | Người liên quan |
| GET | /clans/{c}/events/responsible-candidates | Người phụ trách |
| GET/POST | /clans/{c}/locations | Danh sách/tạo địa điểm |
| GET | /clans/{c}/locations/{id} | Chi tiết địa điểm |
| GET | /maps/places/autocomplete | Tìm địa chỉ qua server |
| GET | /maps/places/detail | Tọa độ/địa chỉ |
| GET | /clans/{c}/members/{m}/anniversaries?year=... | Xem ngày giỗ |
| GET/POST | /clans/{c}/events/{e}/notification-rules | Danh sách/tạo lời nhắc |
| PUT | /clans/{c}/events/{e}/notification-rules/{r} | Sửa lời nhắc, expectedVersion |
| GET | /notifications | Inbox của tài khoản |
| POST | /notifications/{id}/read | Đánh dấu đã đọc, không body |

Event input: name,type,description,startTime,endTime,relatedMemberId,locationId,responsibleUserId. Không gửi clanId/organizer/status trong body. PATCH/publish dùng version đã đọc. Lời nhắc IN_APP, 0–43200 phút, expectedEventVersion, expectedVersion khi sửa. Mọi thời điểm event là giờ Việt Nam không Z/offset. Không tự gửi lại mutation. Nếu lưu thành công nhưng công bố lỗi giữ ID/version bản nháp để tránh tạo trùng. Khi conflict, tải lại dữ liệu; không ghi đè im lặng.

## Scope và giới hạn
- Quyền owner chỉ được xác nhận bằng endpoint member list thành công; BE kiểm tra lại mọi mutation. 403/404 không cấp quyền.
- Calendar tải các page đến last (giới hạn bảo vệ 100 page; báo rõ nếu vượt), sự kiện qua nhiều ngày hiển thị trên từng ngày trừ ngày kết thúc đúng nửa đêm.
- Địa điểm mới mặc định MEMBERS_ONLY, chọn địa điểm có sẵn hoặc tìm Goong qua proxy/nhập tọa độ. Bản đồ mở Google Maps bên ngoài sau xác nhận người dùng; không tự gửi tọa độ hoặc key. Chưa có bản đồ Goong nhúng.
- Xem ngày giỗ theo hồ sơ, áp dụng một ngày vào form; chưa có generate hàng loạt hoặc chỉnh lịch âm. Không chọn hồ sơ đã lưu trữ/đang sống cho giỗ.
- Nhắc lịch theo BE, inbox toàn tài khoản, không giả push OS; không nhảy đến event của clan khác từ inbox không có clanId. Chưa có notification preferences.
- Không triển khai media/finance/cancel/delete trong phạm vi yêu cầu này.

## Smoke test (chưa chạy)
1. Owner đăng nhập, chọn clan, mở Sự kiện. Đổi tháng/lọc/chọn ngày, test nhiều ngày và tháng không dữ liệu.
2. Tạo nháp MEMORIAL, tìm người đã mất, chọn ngày giỗ, chọn responsible, địa điểm; lưu rồi mở chi tiết.
3. Chỉnh giờ/kết thúc, kiểm tra invalid, sửa rồi công bố. Thử lỗi 409 và publish thất bại sau lưu: không tạo trùng.
4. Chọn địa điểm có sẵn hoặc tạo qua map proxy/nhập tay. Mở chỉ đường khi có địa chỉ/tọa độ.
5. Thêm/sửa/tắt lời nhắc, chờ BE phát IN_APP trong môi trường test; mở inbox và đánh dấu đã đọc.
6. Thành viên thường chỉ xem sự kiện cho phép, không thấy action owner. Thử đổi clan/đăng xuất lúc tải. Test 320dp, bàn phím, back.
7. flutter analyze, flutter test, debug APK; kiểm thử iOS và BE staging riêng.

GET /family-members/{id}: đọc hồ sơ liên quan; kiểm tra id và familyTreeId khớp event đã xác thực scope. Chế độ Chưa có ngày dùng GET /clans/{c}/events không from/to và lọc startTime null; mở detail sau khi tạo để không thất lạc bản nháp chưa có ngày.


## Bổ sung hoàn thiện từ 481b4ad (feat/mobile-events-completion)
- FE 848586e2479b999704ec094445fc03029cfad945: backend-events/pages/ApiNotificationsPage.tsx, event-facts.ts, queries.ts, backend-workspace/clan-context.tsx, backend-website/repository.ts, model.ts, app/routes/AppRoutes.tsx.
- BE 44effb825d810b9de4e583f7a28c64be4db0b352: GuestWebsiteController, GuestWebsiteResources, GuestWebsiteResourcesService, WebsiteSharingServiceImpl, EventNotificationController.
- CI Flutter 3.29.3 giữ nguyên; JDK Temurin 17; kiểm tra daemon JVM bằng Gradle init script. 3 dropdown dùng AppDropdown (InputDecorator + DropdownButton) thay vì value/initialValue của FormField, hỗ trợ state controlled; chưa xác nhận thực chạy local 3.41.6.
- Sắp diễn ra: từ now đến +400 ngày, lấy các page theo API, chỉ PUBLISHED và start > now. Phân loại theo giờ VN, thiếu end coi kết thúc lúc 00:00 ngày kế tiếp. Search fold tiếng Việt tại client trong phạm vi đang xem; địa điểm từ API locations đã lọc quyền, không dùng q cho events. Lỗi tải địa điểm không chặn lịch. Draft/unscheduled chỉ owner xác nhận; IndexedStack giữ state sau lần mở tab; dispose khi đổi clan/logout.
- Directions: https://www.google.com/maps/dir/?api=1&destination=...; ưu tiên tọa độ, fallback address, xác nhận trước khi chia sẻ dữ liệu ra map provider.
- Inbox chung theo account: /notifications (AppRoutes.notifications); giữ route cũ redirect. Hiếu tích hợp trên route này; chưa trao đổi trực tiếp. Resolve eventId bằng catalog clan và probe /family-trees?clanId=...; bỏ qua 403/404, kiểm tra clan/id của detail, không suy đoán. Có GET /notifications/preferences và PUT /notifications/preferences/{eventType} body {channel: IN_APP, enabled: bool}; push OS ngoài scope.
- Guest: /families/:slug (giống web) không qua auth guard; login có nhập link/slug. GET /public/clan-websites/{slug}/events trả list projection id/name/description/type/startTime/endTime/timeZone; BE chỉ trả event đã công bố và được chọn chia sẻ. POST /public/clan-websites/{slug}/access body {code}, 43 ký tự, nhận accessToken/expiresAt. Header X-Website-Access-Token, không Bearer; token và data trong bộ nhớ route, clear khi hết hạn/403/404, tải lại khi mở detail/resume/refresh; không dùng nội bộ. BE không cung cấp địa điểm cho guest. OS App Links chưa cấu hình vì chưa có domain/runner xác minh; nhập link và route nội bộ là đường dẫn đã viết. Thu hồi được phát hiện khi revalidate, không tức thời khi offline.
- 409 EVENT_VERSION_CONFLICT: giữ bản người dùng đang sửa, khóa submit, tải version mới và rebase trường chưa sửa, cho review thủ công rồi lưu. Không tự replay mutation.
- Hủy/xóa, thu tiền mặt, duyệt chi, quyết toán, Donation và đề xuất/duyệt event không thay đổi.

## Rà soát sau PR #3 — c85f1f5
- Nhánh fix/events-review-readiness kế thừa cb63126; các sửa lint và test từ nhánh trước chưa có trên main. Không merge tự động.
- Refresh Chưa có ngày giữ dữ liệu chờ xác minh quyền, ẩn bản nháp khi quyền chưa xác định, fallback lịch tháng nếu mất quyền; test bốn tổ hợp thứ tự/permission.
- Conflict: khóa cả Lưu/Công bố, tải bản mới giữ trường thay đổi, bắt buộc xác nhận lại trước mutation. Người phụ trách null/blank fullName dùng nhãn ID. Form địa điểm/reminder giữ mở khi mutation lỗi, không tự replay.
- Lời mời đúng mẫu FE WebsiteSharing.tsx: Mời bạn xem trang dòng họ “...”: https://.../families/slug + dòng Mã truy cập: ... (43 ký tự). Chỉ chuyển code trong bộ nhớ (extra), không URL/token log; hỗ trợ link và code riêng, Back về danh sách, đổi website thay route. Mở event từ inbox sau resolve, mark read/refresh độc lập; route dùng chung /notifications với Hiếu. Không có OS push.
- Smoke Android BE test: owner tạo nháp OTHER, chọn responsible, công bố; member tìm tên/địa điểm, chi tiết, chỉ đường, nhận thông báo hai clan và thử thu hồi quyền; guest dán lời mời, xem event đã chia sẻ, Back, đổi website, code sai/hết hạn/thu hồi. Chỉ chạy trên BE test với account test, không ghi production.

## Rà soát sau PR #4 (13d8126)
- MonthCalendar đo chữ theo TextScaler và font hiện tại, điều chỉnh chiều cao hàng, cho cuộn ngang khi bảy cột không đủ chiều rộng; giữ nút đổi tháng, ngày chọn, chấm sự kiện và semantics có sự kiện. Regression 320×568 ở 1×/2,5×.
- ReminderRuleServiceImpl/NotificationException/ReminderRuleController BE 44effb825d810b9de4e583f7a28c64be4db0b352; FE 848586e2479b999704ec094445fc03029cfad945 repository.ts/EventSections.tsx. Không đổi endpoint: 409 NOTIFICATION_RULE_VERSION_CONFLICT khác EVENT_VERSION_CONFLICT. Tải lại kiểm tra owner, GET event và GET notification-rules, dùng version mới của đúng event/rule; không ghi tự động; form giữ cả ba trường và xác nhận lại trước PUT/POST. 404 NOTIFICATION_NOT_FOUND, EVENT_STATE_CONFLICT (cancelled), 401/403, event 404 hoặc rule biến mất khóa ghi. 404 chung không suy diễn lý do mất quyền/xóa. Đóng dialog mới refresh detail.
