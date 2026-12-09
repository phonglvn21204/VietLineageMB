# API contract (base)

Sources: [BE](https://github.com/phonglvn21204/VietLineage), [FE workspace repository](https://github.com/dbao3175/VietLineage---FrontEnd/blob/main/src/features/backend-workspace/repository.ts).
Static inspection of main branch, not live integration testing.

Subscription mobile: GET /subscriptions, /clans/{id}/subscription, /subscription/usage (owner), /subscription-orders?page=0&size=20, /subscription-orders/{orderId}; POST orders with planCode/planVersion + Idempotency-Key; POST order/cancel with version; POST subscription/cancel with periodId. BE `277302f`, Web `b0fe691`. Use server returned entitlement, never activate from browser return. VNPay HTTPS exact approved origin; SePay QR HTTPS vietqr.app only.

Web parity pass: BE `4261789`, Web `01a5109`. Account notices use existing /notifications and authorized resolveNotice; counts cover loaded pages until last. Report center reads `/reports/me`, `/reports/me/{id}`, `/clans/{clanId}/reports` and `/clans/{clanId}/reports/{id}` (honor contentAvailable). POST reports accepts target FAMILY_MEMBER {treeId,memberId} or FAMILY_RELATIONSHIP {treeId,relationshipId} and matching reason codes. Proposal GET/POST `/family-trees/{treeId}/proposals`; PATCH_MEMBER payload contains expectedVersion and changed fullName/hometown/biography. No direct PATCH, no auto replay, no review writes from Mobile. Historical original not supplied by ProposalResponse; preview compares current version before submit.

2026-12-06 update: BE `bf4e967` confirms approved budget revision (`PATCH /plan/budget`, existing items {id,quantity,unitCost}, optional newItems) and collection deadline (`PATCH /plan/collection-deadline`, closesAt nullable, expectedVersion and reason), under `/clans/{clanId}/events/{eventId}/finance`. See [integration QA](mobile-full-integration-qa.md) for real-device requirements.

| Method | Path (after /api/v1) | Request / response data |
|---|---|---|
| POST | /auth/login | email, password → accessToken, refreshToken, user |
| POST | /auth/refresh | refreshToken → rotated token pair |
| POST | /auth/logout | refreshToken → void |
| GET | /users/me | Account |
| GET | /clans?page=0&size=20 | PageResponse of Clan |
| GET | /clans/{id} | Clan |
| GET | /family-trees?clanId={id}&page=0&size=20 | PageResponse of FamilyTree |
| GET | /clans/{id}/events?page=0&size=20 | PageResponse of EventSummary |

Envelope: status (integer), message, optional errorCode, optional data, timestamp.
Pages use content and last. Protected reads use Authorization: Bearer <accessToken>.
Refresh body is supported by AuthController, independent of browser cookies.
No local role inference. Verify backend access for every clan and resource.
Do not add token logging or retry mutations blindly.
Future modules should add domain interfaces and typed DTO mappings after checking backend controllers.

Graph rendering next: GET /family-trees/{id}/graph, validated scope, nodes and edges,
then interactive layout. Do not treat a tree list as graph functionality.

### Transport foundation
Endpoint paths are centralized in lib/api_client/api_endpoints.dart. Authenticated POST/PUT/PATCH/DELETE helpers are available for future verified endpoints; they do not auto-replay writes on 401 or timeout. No new mutation endpoints are called by this refactor. Model and page decoders validate types and scope. Event status labels map DRAFT, PUBLISHED, CANCELLED from EventStatus.java.

Event feature contracts and exact source refs: [mobile-events.md](mobile-events.md). All event mutations carry expectedVersion when applicable; reminder edits also carry expectedEventVersion. Notification read uses POST without a JSON body.

Donation/finance source reconciliation and rollout inventory: [mobile-donation-finance.md](mobile-donation-finance.md). Scope, versions and idempotency required before money mutations; not a live verification.

### Thư viện ảnh, thông báo, phản ánh và phục hồi ảnh

Đối chiếu BE tại `44effb825d810b9de4e583f7a28c64be4db0b352` và Web tại `f8f73b9dec8c75faa02be9da2fc47fae2ff68e2d`. Tham chiếu BE gồm `ClanMediaAlbumController`, `GuestWebsiteController` và `GuestWebsiteResourcesService`, `ReportController` và `ReportReceiptResponse`, `RestorationController` và `RestorationServiceImpl`.

| Luồng | Endpoint hiện dùng sau `/api/v1` | Điều kiện demo staging |
|---|---|---|
| Thư viện ảnh | GET `/clans/{clanId}/media-albums`, `/clans/{clanId}/media-albums/{albumId}`; khách dùng GET `/public/clan-websites/{slug}/albums` và `/public/clan-websites/{slug}/albums/{albumId}?page=0` | Thành viên có quyền đọc album. Với khách, website đã xuất bản ở chế độ PUBLIC, chọn album trong `guestAlbumIds` và có ảnh thuộc kho quản lý. Mở liên kết gia đình rồi chọn Album công khai, mở album và chạm ảnh. |
| Thông báo | GET `/notifications`, POST `/notifications/{id}/read`, GET chi tiết sự kiện theo clan đã xác minh | Tài khoản có thông báo sự kiện IN_APP. Chạm thông báo chưa đọc, kiểm tra tên sự kiện rồi quay lại xem trạng thái đã đọc. |
| Phản ánh | POST `/clans/{clanId}/reports`, GET `/reports/me`, GET `/reports/me/{id}` | Thành viên gửi phản ánh về trang dòng họ. Người có quyền kết luận trên Web. Thành viên làm mới chi tiết trên Mobile để xem `outcomeCode` hoặc ghi chú nếu BE cấp. |
| Phục hồi ảnh AI | Trong `/clans/{clanId}`, GET `/restoration-usage`, POST `/restoration-uploads`, PUT lên kho, GET `/restoration-uploads/{id}` để kiểm tra lại tệp, POST `/restoration-uploads/{id}/finalize`, POST `/restoration-requests` với `Idempotency-Key`, GET danh sách với bộ lọc `status` và GET chi tiết. Hủy bằng POST `/restoration-requests/{id}/cancel` với `expectedVersion` khi đang `PENDING`. Ảnh dùng GET `/restoration-requests/{id}/original` hoặc `/result`. | Tài khoản được BE cấp quyền, còn lượt và BE đã bật tiếp nhận yêu cầu, kho riêng, worker và nhà cung cấp AI. Chọn JPG/PNG tối đa 10 MB và 20 megapixel, xác nhận và gửi. Mở yêu cầu để theo dõi tự động, đối chiếu hai ảnh bằng thanh kéo và lưu ảnh qua trình chọn tệp Android. |

Phần phục hồi ảnh được đối chiếu với BE `21889c2` (`RestorationController`, DTO và `RestorationServiceImpl`) và Web `f8f73b9` (`backend-restoration`). Ảnh gốc và ảnh kết quả tải qua link ký sẵn khi người dùng yêu cầu. Lệnh hủy gửi một lần và tải lại trạng thái để phản ánh kết quả thực tế của BE.

### Tạo album và thêm ảnh thành viên

Đối chiếu BE `21889c2` (`ClanMediaAlbumController`, `CreateMediaAlbumRequest`, `MediaAlbumServiceImpl`, `MediaAssetServiceImpl`, `MediaAuthorization`, `ImageUploadPolicy`) và Web `f8f73b9` (`backend-heritage/repository.ts`, `model.ts`).

- Tạo album qua POST `/clans/{clanId}/media-albums` với `name`, `description` tùy chọn và `coverUrl: null`. Mobile dùng giới hạn tên 100 ký tự của Web và mô tả tối đa 255 ký tự. Backend quyết định quyền tạo và trả 403 khi từ chối, 409 `DUPLICATE_ALBUM_NAME` khi tên trùng trong cùng dòng họ. Mobile xác minh `clanId` trước khi báo thành công.
- Mobile hiện nút tạo album sau khi GET `/clans/{clanId}/members?page=0&size=1` xác nhận chủ dòng họ (`ClanController.getMembers`, `ClanServiceImpl.getMembers` tại BE `21889c2`). BE còn cấp quyền tạo cho quản trị viên và quản lý đang hoạt động qua `MediaAuthorization.requireAlbumManage`. Hợp đồng hiện hành thiếu trường hoặc API đọc quyền quản lý album của tài khoản hiện tại, nên Mobile chưa hiện nút tạo cho hai nhóm này.
- Thành viên đang hoạt động và chủ dòng họ có thể thêm ảnh vào album sẵn có (`MediaAssetServiceImpl.createAsset` gọi `MediaAuthorization.requireMember`). Thêm ảnh qua POST `/storage/presigned-upload-url` với `targetType: MEDIA_ASSET`, PUT trực tiếp vào kho theo vé ký sẵn, sau đó POST `/clans/{clanId}/media-assets` với `albumId`, `fileUrl`, `mediaType: IMAGE`, `mimeType`, `fileSize` và chú thích tùy chọn. Mobile chọn JPG/PNG/WebP tối đa 20 MB. Bearer chỉ gửi tới API backend. Sau khi backend xác nhận album đích, Mobile tải lại ảnh và số ảnh trong danh sách album.

### Bộ lọc và trạng thái theo Web

Đối chiếu BE `21889c2` (`ReportController`, `ReportInput`, `EventNotificationController`, `EventReminderJobRepository`) và Web `f8f73b9` (`ApiRequestsPage`, `ApiNotificationsPage`, `ApiHeritageAlbumPage`, `ApiRestorationPage`).

- GET `/reports/me?page=0` nhận bộ lọc `status` tùy chọn với `PENDING`, `REVIEWING`, `RESOLVED` hoặc `REJECTED`. Mỗi lần đổi bộ lọc bắt đầu lại từ trang 0.
- GET `/notifications` dùng phân trang hiện có. Bộ lọc và số thông báo chưa đọc tính trên các trang đã tải. Sau khi POST đánh dấu đã đọc được xác nhận, Mobile cập nhật mục tương ứng trong danh sách hiện tại.

Để chạy trên BE test, truyền `--dart-define=API_BASE_URL=https://<origin-be-staging>` khi chạy Flutter. Nếu kho ký sẵn khác origin API, thêm `--dart-define=STORAGE_ALLOWED_ORIGINS=https://<origin-kho>`. API chỉ nhận origin và ứng dụng tự thêm `/api/v1`. Lời gọi xuống kho nhận URL và header ký sẵn từ BE. Mobile kiểm tra hạn, HTTP method và origin trước khi gửi, giữ Bearer ở API app và giữ lại idempotency key khi thử gửi lại cùng ảnh và chế độ.

Với stack PostgreSQL và MinIO trong `docs/local-development.md` của BE, Android dùng `adb reverse` cho cả cổng API và cổng MinIO để giữ nguyên hostname trên URL ký sẵn. Ví dụ với các cổng mặc định:

```powershell
adb reverse tcp:18080 tcp:18080
adb reverse tcp:19000 tcp:19000
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:18080 --dart-define=STORAGE_ALLOWED_ORIGINS=http://localhost:19000
```

`STORAGE_ALLOWED_ORIGINS` phải trùng origin BE trả về. Bản debug chỉ cho phép kho HTTP trên địa chỉ loopback đã cấu hình. Bản release yêu cầu HTTPS cho truyền tải ký sẵn.

BE local được kiểm tra ở commit `21889c2`. Script `scripts/Start-LocalDev.ps1` dùng Docker Compose và cần file `.env` theo cấu hình BE. Script tạo `.env.docker` và nạp tài khoản demo. Mật khẩu nằm ở `LOCAL_DEMO_PASSWORD` trong file local này. Để demo album khách, cấu hình BE với `WEBSITE_SHARING_ENABLED`, `WEBSITE_SHARING_PUBLIC_ENABLED` và `WEBSITE_SHARING_LIMITER_KEY`, sau đó xuất bản website và chọn album chia sẻ trên Web. Để demo AI, cần cấu hình provider, bật `RESTORATION_WORKER_ENABLED`, bật nhận yêu cầu trong cấu hình quản trị BE và cấp lượt cho dòng họ test.


### Donation notification targets (coordinated branch feat/donation-notification-deep-links)
- The existing inbox/count/read routes remain account-wide. Financial notices carry donationId and optionally clanId, refundRequestId or issueId derived from the journal. CAMPAIGN_OPENED carries clanId and campaignId instead of donationId. Validate positive IDs and re-read the target with the authenticated scoped repository; never infer permission from the notice. Legacy server notices with only donationId remain supported. Unread polling is foreground-only. Pending CI and live verification.


### Sandbox payment (2026-12-07)

POST `/donations/{id}/sandbox-payments` sends `{"expectedVersion":0}` only (Idempotency-Key unchanged). BE branch commit cf49ff9 accepts missing legacy sender. Only donor, enabled SANDBOX, pending intent. No real money; IPN/reconciliation remains authoritative. Refund request destination unchanged.


### Refund recipient confirmation (draft)
BE bd3bd0e, Web b7ac242. GET/POST `/donations/{id}/refund-transfers/{transferEntryId}/receipt` uses financial history entry ID (not sandbox attempt). POST expectedVersion/state/reason + Idempotency-Key; authoritative allowedStates, per-transfer guard. No financial projection changes. Image proof unavailable; no public URLs. Requires CI, BE and storage verification before rollout.

### Vietnam time (2026-12-08)

BE 0d7d742 and coordinated fix branch: Event schedule, Bank Hub occurrence and QR expiry are Vietnam wall-clock unless an offset is present. Donation createdAt, financial journal recordedAt, notice createdAt and refund-receipt history are UTC audit timestamps. Explicit offsets take priority. Historical rows written under unknown JVM timezone require audit; no data rewrite. Mobile uses VietnamTime and DateFormatter, never the device timezone for these fields. No API payload or endpoint changes.
