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
