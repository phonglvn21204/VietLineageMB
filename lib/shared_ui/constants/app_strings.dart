import '../../domain/failure.dart';
import '../../domain/utils/vietnam_time.dart';

/// Central source for Vietnamese UI copy, validation, and safe error messages.
abstract final class AppStrings {
  static const appName = 'VietLineage';
  static const tagline = 'Gìn giữ cội nguồn, kết nối thế hệ';
  static const welcomeBack = 'Chào mừng trở về';
  static const homeWelcome = 'Chào mừng đến với VietLineage';
  static const loginIntro = 'Đăng nhập để tiếp nối câu chuyện dòng họ.';
  static const openClan = 'Mở dòng họ';
  static const activeClan = 'Dòng họ đang xem';
  static const dashboardTitle = 'Bảng điều khiển';
  static const savedClanUnavailable =
      'Dòng họ đã chọn không còn khả dụng. Vui lòng chọn lại.';
  static const savedClanRetry =
      'Chưa thể xác minh dòng họ đã chọn. Kiểm tra kết nối và chọn lại; phiên đăng nhập vẫn được giữ.';
  static const eventsExceptCancelled = 'Tất cả trừ đã hủy';
  static const calendarActivities = 'Hoạt động khác';
  static String eventResultCount(int count) => '$count sự kiện';
  static String eventSelectedDay(String day) => 'Ngày đang chọn: $day';
  static String eventEnds(String time) => 'Kết thúc: $time';
  static const eventNoLocation = 'Chưa chọn địa điểm';
  static const eventDeleteDraft = 'Xóa bản nháp';
  static const eventCancelPublished = 'Hủy sự kiện';
  static const eventDeleteDraftConfirm =
      'Xóa bản nháp này? Không thể hoàn tác.';
  static const eventCancelConfirm =
      'Hủy sự kiện đã công bố? Thao tác không tự hoàn tiền.';
  static const eventLocationUnavailable = 'Chưa tải được địa điểm';
  static const templeIllustration = 'Ảnh từ đường minh họa';
  static const heritageIllustration = 'Ảnh minh họa di sản, không thuộc album.';
  static const restorationIllustration =
      'Ảnh minh họa di sản, không phải ảnh gốc hay kết quả phục hồi.';
  static const quickAccess = 'Truy cập nhanh';
  static const genealogyHint = 'Khám phá cội nguồn và các thế hệ.';
  static const eventsHint = 'Theo dõi lịch giỗ và sinh hoạt dòng họ.';
  static const applyFilters = 'Áp dụng';
  static const resetFilters = 'Đặt lại';
  static const clearFilters = 'Xóa bộ lọc';
  static const clearSearch = 'Xóa tìm kiếm';
  static const noMatchingEvents = 'Không có sự kiện phù hợp';
  static String activeFilters(int count) => 'Bộ lọc ($count)';
  static const eventFiltersTitle = 'Bộ lọc sự kiện';
  static const eventBasics = 'Thông tin cơ bản';
  static const eventPeople = 'Người phụ trách';
  static const eventTimePlace = 'Thời gian & địa điểm';
  static const eventOrganizer = 'Ban tổ chức';
  static const eventNotes = 'Mô tả';
  static const login = 'Đăng nhập';
  static const loginAgain = 'Đăng nhập lại';
  static const email = 'Email';
  static const password = 'Mật khẩu';
  static const togglePassword = 'Hiện/ẩn mật khẩu';
  static const invalidEmail = 'Nhập email hợp lệ';
  static const requiredPassword = 'Nhập mật khẩu';
  static const logout = 'Đăng xuất';
  static const logoutConfirmTitle = 'Đăng xuất khỏi VietLineage?';
  static const logoutConfirmBody =
      'Lần sau bạn cần đăng nhập lại bằng email và mật khẩu.';
  static const restoreFailed = 'Không thể khôi phục phiên.';
  static const logoutWarning =
      'Không xác nhận được đăng xuất với máy chủ hoặc bộ nhớ thiết bị.';
  static const sessionExpired = 'Phiên đăng nhập đã hết hạn.';
  static const sessionExpiredLogin =
      'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';
  static const sessionChanged = 'Phiên đăng nhập đã thay đổi.';
  static const chooseClan = 'Chọn dòng họ';
  static const chooseClanHint = 'Chọn dòng họ để vào không gian gia phả.';
  static const noClans = 'Chưa có dòng họ để hiển thị.';
  static const changeClan = 'Đổi dòng họ';
  static const backToClans = 'Về danh sách dòng họ';
  static const workspace = 'Không gian dòng họ';
  static const workspaceDescription = 'Không gian lưu giữ ký ức dòng họ.';
  static const home = 'Trang chủ';
  static const genealogy = 'Gia phả';
  static const familyTrees = 'Cây gia phả';
  static const noTrees = 'Chưa có cây gia phả.';
  static const events = 'Sự kiện';
  static const noEvents = 'Chưa có sự kiện.';
  static const profile = 'Tài khoản';
  static const retry = 'Thử lại';
  static const loadMore = 'Tải thêm';
  static const loading = 'Đang tải…';
  static const unknownError = 'Không thể xử lý dữ liệu. Vui lòng thử lại.';
  static const badRequest = 'Thông tin chưa hợp lệ. Vui lòng kiểm tra lại.';
  static const unauthorized =
      'Thông tin đăng nhập không đúng hoặc phiên đã hết hạn.';
  static const forbidden = 'Bạn không có quyền thực hiện thao tác này.';
  static const notFound = 'Không tìm thấy dữ liệu.';
  static const conflict = 'Dữ liệu đã thay đổi. Vui lòng tải lại.';
  static const rateLimit = 'Quá nhiều yêu cầu. Vui lòng thử lại sau.';
  static const networkError =
      'Không kết nối được máy chủ. Hãy kiểm tra mạng rồi thử lại.';
  static const serverError =
      'Máy chủ chưa xử lý được yêu cầu. Vui lòng thử lại.';
  static const unexpectedScreenError =
      'Màn hình tạm thời gặp sự cố. Hãy quay lại hoặc mở lại mục này.';
  static const websiteSharingUnavailable =
      'Tính năng chia sẻ trang dòng họ hiện chưa khả dụng.';
  static const invalidResponse = 'Phản hồi máy chủ không hợp lệ.';
  static const rejected = 'Máy chủ từ chối yêu cầu.';
  static const scopeMismatch =
      'Dữ liệu không thuộc dòng họ đang chọn. Vui lòng tải lại.';
  static const draft = 'Bản nháp';
  static const published = 'Đã công bố';
  static const cancelled = 'Đã hủy';
  static const unknownStatus = 'Chưa xác định';
  static const confirm = 'Xác nhận';
  static const cancel = 'Hủy';
  static const saveSuccess = 'Lưu dữ liệu thành công';
  static const confirmDelete = 'Bạn có chắc chắn muốn xóa?';

  static const eventCalendar = 'Lịch sự kiện';
  static const newEvent = 'Tạo sự kiện';
  static const editEvent = 'Sửa sự kiện';
  static const eventDetail = 'Chi tiết sự kiện';
  static const eventInformationTab = 'Thông tin sự kiện';
  static const financeCashTab = 'Thu tiền mặt';
  static const financeReportTab = 'Báo cáo';
  static const eventName = 'Tên sự kiện';
  static const eventTypeLabel = 'Loại sự kiện';
  static const eventDescription = 'Nội dung';
  static const start = 'Bắt đầu';
  static const end = 'Kết thúc';
  static const notScheduled = 'Chưa ấn định';
  static const vietnamTime = 'Giờ Việt Nam (GMT+7)';
  static const all = 'Tất cả';
  static const memorial = 'Ngày giỗ / tưởng niệm';
  static const clanMeeting = 'Họp dòng họ';
  static const clanActivity = 'Sinh hoạt dòng họ';
  static const otherEvent = 'Sự kiện khác';
  static const publish = 'Công bố';
  static const saveDraft = 'Lưu bản nháp';
  static const saveEvent = 'Lưu thay đổi';
  static const publishConfirm =
      'Công bố sự kiện để thành viên đủ quyền có thể xem và nhận lời nhắc?';
  static const publishPartial =
      'Đã lưu sự kiện, nhưng chưa công bố được. Hãy kiểm tra lỗi rồi công bố lại, không tạo bản nháp mới.';
  static const invalidEventName = 'Nhập tên từ 1–255 ký tự.';
  static const invalidEnd = 'Giờ kết thúc phải sau giờ bắt đầu.';
  static const publishStart = 'Cần chọn ngày giờ bắt đầu trước khi công bố.';
  static const publishMember = 'Cần chọn người được giỗ trước khi công bố.';
  static const publishPast =
      'Ngày bắt đầu không được trước hôm nay khi công bố.';
  static const aliveMember = 'Người được giỗ không thể là người đang sống.';
  static const memberLabel = 'Người liên quan';
  static const memorialMember = 'Người được giỗ';
  static const responsibleLabel = 'Người phụ trách tổ chức';
  static const locationLabel = 'Địa điểm';
  static const chooseMember = 'Chọn người trong gia phả';
  static const chooseResponsible = 'Chọn người phụ trách';
  static const choosePlace = 'Chọn địa điểm';
  static const noSelection = 'Chưa chọn';
  static const unassigned = 'Chưa phân công';
  static const clear = 'Bỏ chọn';
  static const search = 'Tìm kiếm';
  static const noResults = 'Không có kết quả.';
  static const previousMonth = 'Tháng trước';
  static const nextMonth = 'Tháng sau';
  static const today = 'Hôm nay';
  static const unscheduled = 'Chưa có ngày';
  static const listMode = 'Danh sách';
  static const calendarMode = 'Lịch tháng';
  static const allDays = 'Cả tháng';
  static const noDayEvents = 'Không có sự kiện trong ngày này.';
  static const newPlace = 'Thêm địa điểm';
  static const locationsManage = 'Quản lý địa điểm';
  static const locationEdit = 'Sửa địa điểm';
  static const locationDelete = 'Xóa địa điểm';
  static const locationEmpty = 'Chưa có địa điểm.';
  static const locationEditWarning =
      'Thay đổi địa điểm sẽ ảnh hưởng các sự kiện đang sử dụng địa điểm này.';
  static const locationInUse =
      'Địa điểm đang được sự kiện sử dụng nên không thể xóa.';
  static const locationCommune = 'Xã/phường';
  static const locationDistrict = 'Quận/huyện';
  static const locationProvince = 'Tỉnh/thành phố';
  static const locationDescription = 'Ghi chú';
  static const locationType = 'Loại địa điểm';
  static const locationVisibility = 'Quyền xem';
  static String locationDeleteConfirm(String name) =>
      'Xóa địa điểm "$name"? Không thể hoàn tác.';
  static String locationTypeLabel(String value) => switch (value) {
        'ANCESTRAL_HOUSE' => 'Nhà tổ',
        'CLAN_TEMPLE' => 'Từ đường',
        'CEMETERY' => 'Nghĩa trang',
        'HISTORICAL_SITE' => 'Di tích lịch sử',
        _ => 'Khác',
      };
  static String locationVisibilityLabel(String value) => switch (value) {
        'PUBLIC' => 'Công khai',
        'MEMBERS_ONLY' => 'Thành viên',
        'PRIVATE' => 'Chỉ chủ dòng họ',
        _ => unknownStatus,
      };
  static const placeName = 'Tên địa điểm';
  static const address = 'Địa chỉ';
  static const latitude = 'Vĩ độ';
  static const longitude = 'Kinh độ';
  static const locationClearPin = 'Bỏ ghim tọa độ';
  static const coordinatesError = 'Nhập cả hai tọa độ hợp lệ hoặc để trống.';
  static const placeNameError = 'Tên địa điểm cần 2–255 ký tự.';
  static const findPlace = 'Tìm địa chỉ trên bản đồ';
  static const searchPlaceHint = 'Nhập ít nhất 2 ký tự';
  static const openMap = 'Xem trên bản đồ';
  static const mapUnavailable = 'Chưa có tọa độ hoặc địa chỉ để mở bản đồ.';
  static const mapError = 'Không mở được ứng dụng bản đồ.';
  static const mapExternal =
      'Mở bản đồ bên ngoài sẽ chia sẻ vị trí với nhà cung cấp bản đồ.';
  static const reminders = 'Nhắc lịch cho thành viên';
  static const reminderNote =
      'Thành viên nhận lời nhắc trong ứng dụng khi sự kiện được công bố.';
  static const noReminders = 'Chưa có lời nhắc.';
  static const addReminder = 'Thêm lời nhắc';
  static const editReminder = 'Sửa lời nhắc';
  static const reminderName = 'Nội dung lời nhắc';
  static const reminderMinutes = 'Nhắc trước (phút)';
  static const reminderRuleConflict =
      'Lời nhắc đã được cập nhật ở nơi khác. Hãy tải phiên bản mới.';
  static const reminderEventConflict =
      'Sự kiện đã được cập nhật ở nơi khác. Hãy tải phiên bản mới.';
  static const reminderDeleted = 'Lời nhắc không còn tồn tại.';
  static const reminderUnavailable =
      'Sự kiện không còn khả dụng hoặc bạn không còn quyền xem.';
  static const reminderEventCancelled =
      'Sự kiện đã bị hủy. Không thể lưu lời nhắc.';
  static const reminderNoPermission = 'Bạn không còn quyền quản lý lời nhắc.';
  static const reloadReminderVersion = 'Tải phiên bản mới';
  static const reminderReview =
      'Đã tải phiên bản mới và giữ nội dung bạn nhập. Kiểm tra trước khi lưu.';
  static const reminderConfirm =
      'Lưu nội dung đang nhập vào phiên bản lời nhắc mới nhất?';
  static const calendarHasEvent = 'Có sự kiện';
  static const reminderInvalid = 'Nhập tên hợp lệ và số phút từ 0–43200.';
  static const enabled = 'Đang bật';
  static const disabled = 'Đã tắt';
  static const saveReminder = 'Lưu lời nhắc';
  static const goongPreview = 'Xem bản đồ Goong';
  static const goongUnavailable =
      'Bản đồ Goong chưa được cấu hình trên thiết bị này. Bạn vẫn có thể mở Google Maps.';
  static const goongConsent =
      'Ứng dụng chỉ gửi tọa độ đã lưu của địa điểm này đến Goong để hiển thị bản đồ.';
  static const eventMedia = 'Ảnh sự kiện';
  static const eventMediaAdd = 'Tải ảnh lên';
  static const eventMediaEmpty = 'Chưa có ảnh sự kiện';
  static const eventMediaInvalid =
      'Chọn ảnh JPG, PNG hoặc WebP không quá 20 MB.';
  static const eventMediaDetach = 'Gỡ ảnh khỏi sự kiện';
  static const eventMediaDetachConfirm = 'Gỡ liên kết ảnh khỏi sự kiện này?';
  static const eventMediaReattach = 'Gắn lại ảnh vừa gỡ';
  static const eventMediaExternal =
      'Ảnh riêng tư sẽ được mở bằng liên kết có thời hạn. Không chia sẻ liên kết.';
  static String eventMediaId(int id) => 'Ảnh #$id';
  static String eventOverview(String kind) => switch (kind) {
        'upcoming' => 'Sắp tới (400 ngày)',
        'memorial' => 'Ngày giỗ (12 tháng)',
        'month' => 'Sự kiện tháng đang xem',
        'draft' => 'Bản nháp',
        'past' => 'Đã kết thúc',
        _ => kind
      };
  static String eventCreator(int id) => 'Người tạo: #$id';
  static String eventGeneration(int n) => 'Đời thứ $n';
  static String eventLifeDates(String? birth, String? death) =>
      '${birth ?? '—'} – ${death ?? '—'}';
  static const financeEnvironmentLabel = 'Môi trường';
  static const financeProgress = 'Cập nhật tiến độ';
  static const financeEvidenceFile = 'Chọn ảnh hoặc PDF (tối đa 5 MiB)';
  static const financeEvidenceInvalid = 'Tệp không hợp lệ hoặc vượt 5 MiB.';
  static const financeProofRestart = 'Chọn lại minh chứng và tạo lượt mới';
  static const financeProofRestartRequired =
      'Minh chứng đã thất bại hoặc hết hạn trước khi xác minh. Chọn lại tệp để tạo lượt mới.';
  static const financeSettlementGuide = 'Điều kiện đóng thu và quyết toán';
  static const financeSettlementNotice =
      'Quyết toán chỉ chốt sổ, không chuyển tiền. Dữ liệu có thể thay đổi; máy chủ kiểm tra lại khi xác nhận.';
  static const financeSettlementRejected =
      'Máy chủ chưa cho phép đóng thu hoặc quyết toán. Tải lại và kiểm tra các khoản còn dở.';
  static const financeOpenCampaigns = 'Đợt đóng góp đang mở';
  static const financePendingCashLabel = 'Phiếu thu chờ xử lý';
  static const financePendingExpenses = 'Khoản chi chưa xử lý xong';
  static const financePendingDonations = 'Đóng góp đang chờ';
  static const financePendingRefunds = 'Yêu cầu hoàn tiền chưa kết thúc';
  static const financeEventEndReached =
      'Đã đến mốc kết thúc sự kiện theo lịch.';
  static const financeEventEndPending =
      'Chưa đến mốc kết thúc hoặc chưa có lịch.';
  static String financePendingCount(int count) => '$count khoản cần xử lý';
  static const financeCashDetail = 'Chi tiết phiếu thu';
  static const financeExpenseDetail = 'Chi tiết khoản chi';
  static const financeRecorder = 'Người ghi nhận';
  static const financeConfirmedBy = 'Người xác nhận';
  static const financeApprovedBy = 'Người duyệt';
  static const financePaidBy = 'Người ghi thanh toán';
  static const financeReceivedAt = 'Ngày nhận';
  static const financeConfirmedAt = 'Ngày xác nhận';
  static const financeApprovedAt = 'Ngày duyệt';
  static const financePaidAt = 'Ngày thanh toán';
  static const financeMethod = 'Phương thức';
  static const financeBudgetComparison = 'Dự toán so với thực chi';
  static const financeRemainingBudget = 'Dự toán còn lại';
  static const financeBooks = 'Sổ sách tài chính';
  static const financeContributionsBook = 'Đóng góp';
  static const financeEntriesBook = 'Sổ thu chi';
  static const financeHistoryBook = 'Lịch sử thao tác';
  static const financeBookEmpty = 'Chưa có dữ liệu.';
  static String financeProofNumber(int id) => 'Xem minh chứng #$id';
  static String financeVersion(int version) => 'Phiên bản kết quả: $version';
  static String financeBookOperation(String value) =>
      switch (value.split(':').first) {
        'BANK_DONATION' => donationDetail,
        'CASH_CONTRIBUTION' || 'CREATE_CASH' => financeCashDetail,
        'CREATE_PLAN' => financeCreatePlan,
        'UPDATE_PLAN' => financeEditPlan,
        'WORK_PROGRESS' => financeProgress,
        'CREATE_EXPENSE' || 'UPDATE_EXPENSE' => financeExpenseDetail,
        'CASH_RECEIPT' || 'CASH_CONFIRMED' => 'Ghi nhận thu tiền mặt',
        'CASH_REFUND' => 'Hoàn tiền mặt',
        'EXPENSE_PAYMENT' => 'Ghi nhận thanh toán',
        'EXPENSE_RETURN' => 'Thu hồi khoản chi',
        _ => financeAction(value.split(':').first),
      };
  static const eventTimeline = 'Tiến trình sự kiện';
  static const timelineDraft = 'Bản nháp';
  static const timelineCancelled = 'Đã hủy';
  static const timelineUpcoming = 'Chưa đến lịch';
  static const timelineOngoing = 'Trong khoảng thời gian dự kiến';
  static const timelineScheduledPast = 'Đã qua lịch dự kiến';
  static const timelineBudgetApproved = 'Dự toán đã duyệt';
  static const timelineFundraising = 'Kế hoạch đang mở thu';
  static const timelineCollectionClosed = 'Kế hoạch đã đóng thu';
  static const timelineNotConfirmed = 'Chưa có xác nhận';
  static const timelinePreparation = 'Chuẩn bị';
  static const timelineAllItemsDone = 'Các hạng mục đã đánh dấu hoàn thành';
  static const timelineMemorial = 'Ngày giỗ';
  static const timelineEvent = 'Diễn ra sự kiện';
  static const refundReceiptTitle = 'Xác nhận đã nhận tiền hoàn';
  static const refundReceiptCheck =
      'Kiểm tra tài khoản và số tiền trước khi xác nhận. Nếu là Sandbox, đây chỉ là giao dịch thử nghiệm.';
  static const refundReceiptReason = 'Nội dung phản hồi';
  static const refundReceiptProofPending =
      'Đính kèm ảnh minh chứng đang hoàn thiện. Không gửi thông tin ngân hàng nhạy cảm trong nội dung.';
  static const refundReceiptSend = 'Xác nhận gửi';
  static const refundReceiptHistory = 'Lịch sử xác nhận (50 cập nhật mới nhất)';
  static String refundReceiptTime(String value) =>
      VietnamTime.format(value, ServerClock.utc) ?? unknownStatus;
  static String refundReceiptState(String value) => switch (value) {
        'AWAITING_CONFIRMATION' => 'Chờ người nhận xác nhận',
        'RECEIVED' => 'Thành viên đã xác nhận nhận tiền',
        'NOT_RECEIVED' => 'Thành viên báo chưa nhận tiền',
        'UNDER_REVIEW' => 'Đang đối soát phản ánh',
        'AWAITING_RECONFIRMATION' => 'Đã phản hồi, chờ xác nhận lại',
        _ => donationUnknown,
      };
  static String refundReceiptAction(String value) => switch (value) {
        'RECEIVED' => 'Tôi đã nhận được tiền',
        'NOT_RECEIVED' => 'Tôi chưa nhận được tiền',
        'UNDER_REVIEW' => 'Bắt đầu đối soát',
        'AWAITING_RECONFIRMATION' => 'Phản hồi, yêu cầu xác nhận lại',
        _ => donationUnknown,
      };
  static const refundTransfers = 'Các lần ghi nhận hoàn tiền';
  static const refundNoTransfers = 'Chưa có lần hoàn tiền được ghi nhận.';
  static const refundRecordedTransfer = 'Đã ghi nhận hoàn tiền';
  static const financeSandboxLabel = 'Đối soát tự động';
  static const sandboxBadge = 'SEPAY SANDBOX';
  static const sandboxTestAmount = 'Số tiền thử nghiệm';
  static const sandboxTransactionType = 'Loại giao dịch';
  static const sandboxCredit = 'Tiền vào (Credit)';
  static const sandboxRefundNotice =
      'Mô phỏng tiền ra qua SePay Sandbox. Không chuyển tiền thật tới tài khoản nhận hoàn.';
  static const sandboxPayment = 'Mô phỏng thanh toán';
  static const sandboxQuickPayment = 'Mô phỏng thanh toán';
  static const sandboxQuickHint = 'Chờ SePay xác nhận và đối soát tự động.';
  static const sandboxQuickSubmit = 'Mô phỏng giao dịch';
  static const sandboxChecking = 'Đang kiểm tra cổng chuyển khoản…';
  static const sandboxCheckStatus = 'Kiểm tra trạng thái giao dịch';
  static const sandboxExpired =
      'Mã đóng góp đã hết hạn, không thể gửi giao dịch mới.';
  static const sandboxAwaiting =
      'Đang chờ đối soát từ máy chủ. Không gửi thêm giao dịch cho khoản đóng góp này.';
  static const sandboxRefund = 'Hoàn tiền tự động';
  static const sandboxNotice =
      'Tạo giao dịch thử nghiệm qua SePay. Không trừ tiền thật.';
  static const sandboxUnavailable =
      'Chức năng chuyển khoản tự động hiện chưa khả dụng.';
  static const sandboxConfirm = 'Xác nhận chuyển khoản';
  static const sandboxRefundBlocked =
      'Đang có lệnh hoàn tiền chờ đối soát. Hãy kiểm tra lại trước khi ghi nhận hoặc giải phóng tiền.';
  static String sandboxStatus(String status) => switch (status) {
        'SUBMITTING' => 'Đang gửi yêu cầu chuyển khoản',
        'SUBMITTED' => 'Đã gửi, chờ ngân hàng xác nhận',
        'UNKNOWN' => 'Chưa xác định kết quả',
        'CONFIRMED' => 'Đã xác nhận giao dịch',
        _ => unknownStatus,
      };
  static const financeManage = 'Quản lý thu chi';
  static const financeCreatePlan = 'Lập dự toán';
  static const financeEditPlan = 'Sửa dự toán';
  static const financeReviseBudget = 'Điều chỉnh dự toán đã duyệt';
  static const financeCollectionDeadline = 'Hạn đóng thu (giờ Việt Nam)';
  static const financeClearDeadline = 'Bỏ hạn đóng thu';
  static const financeDeadlineUnset = 'Chưa đặt hạn đóng thu';
  static const financeDeadlineFormat = 'Hạn đóng thu (yyyy-MM-ddTHH:mm:ss)';
  static const financeBudgetCoverage = 'Dự trù thu – chi';
  static const financeBudgetCovered = 'Đủ dự toán';
  static const financeNetCollected = 'Thực thu ròng';
  static String financeBudgetShortfall(String amount) => 'Thiếu $amount';
  static String financeBudgetSurplus(String amount) => 'Dư $amount';
  static const financeCashGuide =
      'Phiếu chờ xác nhận chưa được cộng vào số đã thu.';
  static const financeOwnerCash = 'Phiếu thu tiền mặt';
  static const financeCreateCash = 'Lập phiếu thu';
  static const financeCreateExpense = 'Lập khoản chi';
  static const financeEditExpense = 'Sửa khoản chi';
  static const financeItemName = 'Tên hạng mục';
  static const financePlanName = 'Tên kế hoạch';
  static const financePurpose = 'Mục đích';
  static const financeUnitCost = 'Đơn giá (VND)';
  static const financeQuantityInput = 'Số lượng';
  static const financeAssignee = 'Người phụ trách';
  static const financeDonor = 'Người đóng góp';
  static const financeCollector = 'Người thu';
  static const financeReceiptNumber = 'Số phiếu';
  static const financePayee = 'Người nhận';
  static const financeDescription = 'Nội dung';
  static const financeAddItem = 'Thêm hạng mục';
  static const financeInvalid =
      'Vui lòng kiểm tra nội dung, số tiền và thời gian.';
  static const financeRecordedOnly =
      'Chỉ ghi nhận giao dịch có thật; không thực hiện chuyển tiền.';
  static const financeTime = 'Giờ Việt Nam (yyyy-MM-ddTHH:mm:ss)';
  static const financeConfirm = 'Xác nhận ghi nhận';
  static const financeRetryIntent = 'Gửi lại đúng yêu cầu trước';
  static String financeAction(String value) => switch (value) {
        'APPROVE' => 'Duyệt',
        'OPEN' => 'Mở gây quỹ',
        'CLOSE' => 'Đóng gây quỹ',
        'SETTLE' => 'Quyết toán',
        'CONFIRM' => 'Xác nhận thu',
        'REJECT' => 'Từ chối',
        'REFUND' => 'Ghi nhận hoàn',
        'SUBMIT' => 'Trình duyệt',
        'CANCEL' => 'Hủy',
        'RECORD_PAYMENT' => 'Ghi nhận đã chi',
        'RECORD_RETURN' => 'Ghi nhận thu hồi',
        _ => value
      };
  static const financeEvent = 'Tài chính sự kiện';
  static const financePlan = 'Kế hoạch & dự toán';
  static const financeMyCash = 'Phiếu tiền mặt của tôi';
  static const financeExpenses = 'Khoản chi';
  static const financeReport = 'Báo cáo & quyết toán';
  static const financeBudget = 'Tổng dự toán';
  static const financeSpent = 'Đã chi';
  static const financeReturned = 'Đã thu hồi';
  static const financeExpenseReserved = 'Đang giữ cho khoản chi';
  static const financeAllocationIn = 'Điều chuyển vào';
  static const financeAllocationOut = 'Điều chuyển ra';
  static const financeBalance = 'Số dư sổ';
  static const financeAvailable = 'Khả dụng';
  static const financeBank = 'Chuyển khoản';
  static const financeCash = 'Tiền mặt';
  static const financePlanNotVisible =
      'Chưa có kế hoạch tài chính được phép xem. Liên hệ chủ dòng họ để biết thêm thông tin.';
  static const financeNoCash = 'Chưa có phiếu tiền mặt của bạn.';
  static const financeNoExpense = 'Chưa có khoản chi được phép xem.';
  static const financeUnavailable =
      'Không có kế hoạch hoặc bạn chưa được phép xem.';
  static const financePendingCash =
      'Phiếu chờ xác nhận, chưa cộng vào tổng thu.';
  static const financeApprovedNotPaid = 'Đã duyệt, chưa ghi nhận đã chi.';
  static const financeSnapshot = 'Báo cáo chốt tại thời điểm quyết toán.';
  static String financeQuantity(int value) => 'Số lượng: $value';
  static String financeEnvironment(String value) =>
      value == 'SANDBOX' ? 'Đối soát tự động' : 'Ghi nhận tiêu chuẩn';
  static String financeState(String value) => switch (value) {
        'DRAFT' => 'Bản nháp',
        'APPROVED' => 'Đã duyệt',
        'FUNDRAISING' => 'Đang thu',
        'CLOSED' => 'Đã đóng thu',
        'SETTLED' => 'Đã quyết toán',
        'PENDING' => 'Chờ xác nhận',
        'CONFIRMED' => 'Đã xác nhận',
        'REJECTED' => 'Đã từ chối',
        'SUBMITTED' => 'Chờ duyệt',
        'PAID' => 'Đã chi',
        'CANCELLED' => 'Đã hủy',
        _ => donationUnknown,
      };
  static String financeWorkState(String value) => switch (value) {
        'TODO' => 'Chưa thực hiện',
        'IN_PROGRESS' => 'Đang thực hiện',
        'DONE' => 'Hoàn tất',
        _ => donationUnknown,
      };

  static const bankManagement = 'Ngân hàng SePay';
  static const bankTransactions = 'Giao dịch ngân hàng';
  static const bankTransactionsEmpty = 'Không có giao dịch phù hợp.';
  static const bankReviewRequired = 'Cần đối soát';
  static const bankReviewNotice =
      'Đối soát không chuyển tiền. Máy chủ xác minh tài khoản, giao dịch và khoản đóng góp; chỉ trạng thái do máy chủ trả về là kết quả.';
  static const bankMatch = 'Ghép giao dịch';
  static const bankIgnore = 'Bỏ qua giao dịch';
  static const bankNoMatch = 'Không có khoản chờ xác nhận cùng số tiền.';
  static const bankReviewReason = 'Lý do đối soát';
  static String bankMatchedDonation(int id) => 'Khoản đóng góp #$id';
  static String bankDirection(String direction) =>
      direction == 'credit' ? 'Tiền vào' : 'Tiền ra';
  static String bankTransactionState(String status) => switch (status) {
        'REVIEW_REQUIRED' => bankReviewRequired,
        'MATCHED' => 'Đã ghép',
        'CONFIRMED' => 'Đã xác nhận',
        'IGNORED' => 'Đã bỏ qua',
        'PENDING' => 'Đang xử lý',
        _ => status,
      };
  static String bankTransactionReason(String reason) => switch (reason) {
        'MISSING_PAYMENT_CODE' => 'Thiếu mã thanh toán',
        'AMBIGUOUS_PAYMENT_CODE' => 'Có nhiều mã thanh toán',
        'UNKNOWN_PAYMENT_CODE' => 'Mã thanh toán không khớp',
        'ACCOUNT_MISMATCH' => 'Không khớp tài khoản',
        'OWNER_DISMISSED' => 'Chủ dòng họ bỏ qua',
        'NOT_A_RECEIPT' => 'Không phải khoản thu',
        _ => reason,
      };
  static const bankNoAccounts = 'Chưa có tài khoản ngân hàng liên kết.';
  static const bankDisabled = 'Tính năng kết nối ngân hàng hiện chưa khả dụng.';
  static const bankAuthorization = 'Cần xác thực bởi chủ dòng họ hiện tại.';
  static const bankPendingLost =
      'Có phiên liên kết đang chờ. Nếu mất đường dẫn, chờ hết hạn rồi kiểm tra lại; không tạo phiên mới.';
  static const bankContinue = 'Tiếp tục trên SePay';
  static const bankSync = 'Đồng bộ tài khoản';
  static const bankLaunchError = 'Không mở được trình duyệt.';
  static const bankExternalConfirm =
      'Bạn sẽ thực hiện thao tác tại SePay. Hãy quay lại ứng dụng để xem kết quả xác nhận.';
  static String bankState(String value) => switch (value) {
        'DISCONNECTED' => 'Chưa kết nối',
        'PENDING' => 'Đang chờ liên kết',
        'CONNECTED' => 'Đã kết nối',
        'REAUTHORIZATION_REQUIRED' => 'Cần xác thực lại',
        'ACTIVE' => 'Đang hoạt động',
        'INACTIVE' => 'Không hoạt động',
        'UNLINKED' => 'Đã ngắt liên kết',
        'SUSPENDED' => 'Tạm ngưng',
        _ => donationUnknown,
      };
  static String bankPurpose(String value) => switch (value) {
        'LINK_BANK_ACCOUNT' => 'Liên kết tài khoản mới',
        'UNLINK_BANK_ACCOUNT' => 'Ngắt liên kết',
        'REACTIVATE_BANK_ACCOUNT' => 'Kích hoạt lại',
        _ => donationUnknown,
      };

  static const donationFinance = 'Đóng góp & thu chi';
  static const donationFinanceIntro = 'Đợt đóng góp và khoản tiền của bạn';
  static const donationCampaigns = 'Đợt đóng góp';
  static const campaignManage = 'Quản trị đợt đóng góp';
  static const campaignCreate = 'Tạo đợt đóng góp';
  static const campaignEdit = 'Sửa đợt đóng góp';
  static const campaignName = 'Tên đợt đóng góp';
  static const campaignPurpose = 'Mục đích';
  static const campaignStart = 'Ngày mở (giờ Việt Nam)';
  static const campaignEnd = 'Ngày đóng (giờ Việt Nam)';
  static const campaignStartRequired = 'Chọn ngày mở trước khi đặt ngày đóng.';
  static const campaignEndAfterStart = 'Ngày đóng phải sau ngày mở.';
  static const configDateHint = 'YYYY-MM-DDTHH:mm:ss';
  static const configKeep = 'Giữ nguyên cấu hình đang gắn';
  static const configReload =
      'Tải lại dữ liệu trước khi thực hiện tiếp. Nếu yêu cầu trước chưa rõ kết quả, kiểm tra danh sách trước khi tạo lại.';
  static const configConfirm = 'Xác nhận lưu cấu hình này?';
  static const configInvalid =
      'Kiểm tra thông tin, độ dài và định dạng ngày giờ.';
  static const fundManage = 'Tài khoản quỹ';
  static const fundCreate = 'Thêm tài khoản quỹ';
  static const fundEdit = 'Sửa tài khoản quỹ';
  static const fundEnabled = 'Đang bật';
  static const fundDisabled = 'Đang tắt';
  static const fundDeclared =
      'Tài khoản do chủ dòng họ khai báo, chưa xác minh ngân hàng.';
  static const fundIdentity = 'Mã ngân hàng (theo dữ liệu ngân hàng)';
  static const fundEmpty = 'Chưa có tài khoản quỹ.';
  static const fundVersionNotice =
      'Thay đổi sẽ tạo phiên bản quỹ mới. Đợt bản nháp phải chọn lại phiên bản mới nhất nếu muốn dùng phiên bản mới.';
  static const campaignOpen = 'Mở đợt';
  static const campaignClose = 'Đóng đợt';
  static const campaignCancel = 'Hủy đợt';
  static const campaignCancelReason = 'Lý do hủy';
  static const campaignCancelReasonInvalid =
      'Nhập lý do hủy hợp lệ, tối đa 2000 ký tự.';
  static const campaignCancelNotice =
      'Hủy đợt không tự hoàn tiền. Các khoản đã ghi nhận cần được xử lý theo quy trình hoàn tiền.';
  static const campaignConfirmNotice =
      'Xác nhận thay đổi trạng thái đợt đóng góp. Máy chủ sẽ kiểm tra các điều kiện hiện tại.';
  static const campaignOpenMissing =
      'Cần mục đích, quy tắc hủy, liên hệ, ngày mở và tài khoản quỹ. Máy chủ kiểm tra tài khoản và kế hoạch tài chính khi mở.';
  static const donationCampaign = 'Chi tiết đợt đóng góp';
  static const donationMine = 'Đóng góp của tôi';
  static const donationEmpty = 'Chưa có khoản đóng góp trong dòng họ này.';
  static const campaignEmpty = 'Chưa có đợt đóng góp phù hợp.';
  static const donationUnknown = 'Chưa có số liệu';
  static const donationLegacy = 'Dữ liệu cũ · chưa đối soát';
  static const donationPending = 'Chờ đối soát';
  static const donationConfirmed = 'Đã ghi nhận';
  static const donationFailed = 'Không được ghi nhận';
  static const donationRefunded = 'Đã hoàn toàn bộ';
  static const donationPartial = 'Đã hoàn một phần';
  static const donationRefundDue = 'Có khoản cần xử lý hoàn tiền.';
  static const refundManagement = 'Hoàn tiền và xử lý khoản đóng góp';
  static const proofReceipt = 'Tải biên nhận chuyển khoản';
  static const proofPrivacy =
      'Minh chứng riêng tư, chỉ dùng ảnh JPG, PNG hoặc WebP tối đa 5 MB.';
  static const proofInvalidImage = 'Ảnh không hợp lệ hoặc vượt 5 MB.';
  static const proofUpload = 'Tải và xác minh minh chứng';
  static const proofView = 'Xem minh chứng';
  static const proofSelected = 'Đã chọn ảnh';
  static const proofUncertain =
      'Chưa nhận được mã upload. Không tự tạo lại trong phiên này.';
  static const proofRecordNotice =
      'Chỉ ghi nhận giao dịch đã thực sự phát sinh. Không tạo lệnh chuyển tiền.';
  static const proofBankReference = 'Mã tham chiếu ngân hàng';
  static const proofBankTime = 'Thời điểm giao dịch (giờ Việt Nam)';
  static const proofConsentId = 'Mã đồng ý số tiền lệch (nếu có)';
  static String proofVerified(int id) => 'Minh chứng đã xác minh #$id';
  static const refundEmpty = 'Chưa có yêu cầu hoàn tiền.';
  static const refundNotTransfer =
      'Gửi yêu cầu hoặc duyệt không đồng nghĩa đã hoàn tiền. Số tiền đã hoàn chỉ cập nhật khi hệ thống xác nhận giao dịch hoàn tất.';
  static const refundRequested = 'Số đề nghị';
  static const refundApproved = 'Số được duyệt';
  static const refundReleased = 'Đã giải phóng khoản giữ';
  static const refundAvailable = 'Có thể đề nghị hoàn';
  static const refundReleaseConfirm =
      'Tôi xác nhận không có giao dịch hoàn tiền đang xử lý ngoài hệ thống.';
  static String refundStatus(String status) => switch (status) {
        'REQUESTED' => 'Chờ duyệt',
        'APPROVED' => 'Đã duyệt, chưa hoàn',
        'PARTIALLY_COMPLETED' => 'Đã ghi nhận hoàn một phần',
        'COMPLETED' => 'Đã ghi nhận tiền hoàn',
        'REJECTED' => 'Đã từ chối',
        'WITHDRAWN' => 'Đã rút',
        'RELEASED' => 'Đã giải phóng',
        'PARTIALLY_RELEASED' => 'Hoàn một phần, đã giải phóng phần còn lại',
        _ => status,
      };
  static String donationOperation(String action) => switch (action) {
        'requestRefund' => 'Gửi yêu cầu hoàn tiền',
        'approveRefund' => 'Duyệt yêu cầu',
        'rejectRefund' => 'Từ chối yêu cầu',
        'withdrawRefund' => 'Rút yêu cầu',
        'releaseRefund' => 'Giải phóng khoản giữ',
        'rejectClaim' => 'Từ chối ghi nhận khoản đóng góp',
        'confirmClaim' => 'Xác nhận đã nhận tiền',
        'recordRefund' => 'Ghi nhận tiền đã hoàn',
        'openIssue' => 'Báo vấn đề',
        _ => donationUnknown,
      };
  static const donationSummary = 'Tổng ghi nhận';
  static const donationNotices = 'Thông báo đóng góp';
  static const donationManagement = 'Quản lý đóng góp';
  static const donationLedger = 'Sổ đóng góp dòng họ';
  static const donationOwnerPending = 'Toàn dòng họ chờ xác nhận (số đăng ký)';
  static const donationDonorUnknown = 'Chưa có tên người đóng góp';
  static const donationLedgerEmpty =
      'Không có khoản đóng góp phù hợp trong sổ.';
  static const donationNoticeIntro =
      'Đợt đóng góp mới, cập nhật đóng góp và hoàn tiền của tài khoản';
  static const donationNoticeEmpty = 'Không có thông báo đóng góp phù hợp.';
  static const donationUnreadUnknown = 'Chưa tải được số thông báo chưa đọc.';
  static String donationUnreadCount(int count) => '$count thông báo chưa đọc';
  static String donationNoticeKind(String kind) => switch (kind) {
        'CAMPAIGN_OPENED' => 'Có đợt đóng góp mới',
        'REFUND_TRANSFER' => 'Đã ghi nhận chuyển hoàn — chờ xác nhận nhận tiền',
        'SANDBOX_REFUND' => 'Sandbox: đã đối soát hoàn tiền — chờ xác nhận',
        'REFUND_RECEIVED' => 'Thành viên đã xác nhận nhận tiền',
        'REFUND_NOT_RECEIVED' => 'Thành viên báo chưa nhận tiền hoàn',
        'REFUND_UNDER_REVIEW' => 'Đang đối soát phản ánh hoàn tiền',
        'REFUND_AWAITING_RECONFIRMATION' => 'Đã phản hồi — chờ xác nhận lại',
        'CREATE_DONATION' => 'Có đăng ký đóng góp mới cần đối chiếu',
        'CAMPAIGN_CANCELLED' => 'Đợt đóng góp đã hủy',
        _ => donationEntryKind(kind),
      };
  static const donationPurposeRecorded = 'Đã ghi nhận cho mục đích';
  static const donationNoTarget = 'Không đặt mục tiêu';
  static const donationSupport = 'Liên hệ hỗ trợ';
  static const donationCancellationRules = 'Quy tắc khi hủy';
  static const donationPersonalRecorded =
      'Cá nhân đã được xác nhận (trước hoàn tiền)';
  static const donationPersonalPending = 'Khoản của tôi chờ xác nhận';
  static const donationOverviewLimit =
      'Chưa thể tải hết dữ liệu, không tính tổng từ một phần danh sách.';
  static String donationCampaignCount(int count) => '$count đợt đóng góp';
  static String donationRegistrationCount(int count) => '$count lần đăng ký';
  static String donationProgress(String percent) => '$percent% mục tiêu';
  static const donationReceived = 'Đã ghi nhận';
  static const donationNet = 'Thu ròng đã ghi nhận';
  static const donationTarget = 'Mục tiêu';
  static const donationDeclared = 'Số tiền đăng ký';
  static const donationRefund = 'Đã hoàn';
  static const donationReserved = 'Đang giữ để hoàn';
  static const donationNotBankBalance =
      'Số ghi nhận trong sổ, không phải số dư ngân hàng.';
  static const donationCreate = 'Tạo khoản đóng góp';
  static const donationQuickAdd = 'Thêm đóng góp';
  static const donationSelectCampaign = 'Chọn đợt đang tiếp nhận đóng góp';
  static const donationNoOpenCampaign =
      'Chưa có đợt đang mở và có tài khoản quỹ hợp lệ.';
  static const storageOriginBlocked =
      'Địa chỉ kho lưu trữ chưa được phép trong cấu hình ứng dụng. Hãy kiểm tra STORAGE_ALLOWED_ORIGINS.';
  static const storageTicketExpired =
      'Liên kết tải ảnh đã hết hạn. Hãy chọn lại ảnh để lấy liên kết mới.';
  static const storageTicketRejected =
      'Kho lưu trữ từ chối liên kết đã ký. Hãy thử lại với liên kết mới hoặc kiểm tra cấu hình kho.';
  static const storageNetworkFailed =
      'Không kết nối được kho lưu trữ. Hãy kiểm tra mạng và địa chỉ kho.';
  static const graphFitAll = 'Thu vừa toàn bộ sơ đồ';
  static const donationAmountVnd = 'Số tiền (VND)';
  static const donationAmountInvalid =
      'Nhập số nguyên từ 1 đến 999.999.999.999 đồng.';
  static const donationMessage = 'Lời nhắn (không bắt buộc)';
  static const donationMessageInvalid = 'Tối đa 255 ký tự, không xuống dòng.';
  static const donationCreateNotice = 'Tạo khoản chưa xác nhận đã nhận tiền.';
  static const donationClosed = 'Đợt này hiện chưa tiếp nhận đóng góp.';
  static const donationCheck = 'Kiểm tra lại';
  static const donationReviewVersion =
      'Đợt hoặc tài khoản nhận đã thay đổi. Hãy xem lại dữ liệu mới trước khi gửi.';
  static const donationUncertain =
      'Yêu cầu trước chưa có kết quả chắc chắn. Kiểm tra lịch sử; không tạo khoản khác khi chưa đối chiếu.';
  static const donationReplay = 'Thử lại cùng yêu cầu';
  static const donationDetail = 'Chi tiết khoản đóng góp';
  static const donationTransfer = 'Thông tin chuyển khoản';
  static const donationQr = 'QR chuyển khoản đóng góp';
  static const donationQrUnavailable =
      'Chưa tải được QR. Dùng thông tin chuyển khoản nếu còn hạn.';
  static const donationExpired =
      'Mã đã hết hạn. Không chuyển lại; nếu đã chuyển, hãy kiểm tra trạng thái.';
  static const donationBank = 'Ngân hàng';
  static const donationHolder = 'Chủ tài khoản';
  static const donationAccount = 'Số tài khoản';
  static const donationContent = 'Nội dung chuyển khoản';
  static const donationCode = 'Mã thanh toán';
  static const donationCopied = 'Đã sao chép.';
  static const donationCopyFailed =
      'Chưa sao chép được. Có thể chọn thông tin để sao chép.';
  static const donationPendingNotice =
      'Quét QR hoặc mở ngân hàng chưa phải xác nhận thanh toán. Hãy chờ hệ thống xác nhận đã nhận tiền.';
  static const donationHistory = 'Lịch sử xử lý';
  static const donationHistoryEmpty = 'Chưa có lịch sử xử lý.';
  static String vndAmount(String value) => '$value đ';
  static String donationOpens(String value) => 'Bắt đầu: $value';
  static String donationCloses(String value) => 'Kết thúc: $value';
  static String donationDeadline(String value) =>
      'Hiệu lực đến $value (giờ Việt Nam)';
  static String donationCopy(String label) => 'Sao chép $label';
  static String donationConfirm(String amount) =>
      'Đăng ký đóng góp $amount? Chưa có tiền được chuyển ở bước này.';
  static String campaignStatus(String value) => switch (value) {
        'DRAFT' => 'Bản nháp',
        'OPEN' => 'Đang tiếp nhận',
        'CLOSED' => 'Đã đóng',
        'CANCELLED' => 'Đã hủy',
        _ => donationUnknown,
      };
  static String donationEntryKind(String value) => switch (value) {
        'CREATE_DONATION' => 'Đăng ký đóng góp',
        'REVIEW' => 'Đối soát',
        'REQUEST_REFUND' => 'Yêu cầu hoàn tiền',
        'APPROVE_REFUND' => 'Xử lý yêu cầu hoàn',
        'RECORD_REFUND' => 'Ghi nhận hoàn tiền',
        'WITHDRAW_REFUND' => 'Rút yêu cầu hoàn tiền',
        'RELEASE_REFUND' => 'Giải phóng khoản giữ hoàn',
        'ADJUST' => 'Điều chỉnh',
        _ => 'Cập nhật sổ đóng góp',
      };

  static const memberLibraryIntro =
      'Ảnh và tư liệu được chia sẻ trong dòng họ.';
  static const noAlbums = 'Thư viện chưa có album nào.';
  static const emptyAlbum = 'Album chưa có tư liệu.';
  static const mediaAddPhoto = 'Thêm ảnh';
  static String galleryPosition(int current, int total) =>
      'Ảnh $current / $total';
  static const galleryPrevious = 'Ảnh trước';
  static const galleryNext = 'Ảnh tiếp theo';
  static const reportAllStatuses = 'Tất cả trạng thái';
  static const reportNoMatch = 'Không có phản ánh ở trạng thái đã chọn.';
  static String notificationLoadedUnread(int count) =>
      '$count chưa đọc trong danh sách đã tải';
  static const restorationQuotaTitle = 'Lượt phục hồi';
  static String restorationJobNumber(int id) => 'Lượt phục hồi #$id';
  static const albumCreate = 'Tạo album';
  static const albumName = 'Tên album';
  static const albumDescription = 'Mô tả (không bắt buộc)';
  static const albumNameRequired = 'Nhập tên album.';
  static const albumInvalidDetails = 'Tên hoặc mô tả album không hợp lệ.';
  static const albumDuplicateName = 'Dòng họ đã có album với tên này.';
  static const albumCreateForbidden =
      'Bạn không có quyền tạo album cho dòng họ này.';
  static const albumCreated = 'Đã tạo album.';
  static const mediaCaption = 'Chú thích ảnh';
  static const mediaChoosePhoto = 'Chọn ảnh từ điện thoại';
  static const mediaInvalidPhoto =
      'Chọn ảnh JPG, PNG hoặc WebP có kích thước tối đa 20 MB.';
  static const mediaStorageUnavailable =
      'Kho lưu trữ chưa được cấu hình hoặc liên kết đã hết hạn.';
  static const mediaUploadFailed = 'Không tải được ảnh lên kho lưu trữ.';
  static const mediaUploaded = 'Đã thêm ảnh vào album.';
  static const mediaFile = 'Tệp tư liệu';
  static const photoLibraryPermission =
      'Hãy cấp quyền truy cập thư viện ảnh trong cài đặt rồi thử lại.';
  static const photoPickerUnavailable =
      'Không mở được thư viện ảnh. Vui lòng thử lại.';
  static const mediaUnavailable = 'Không mở được tư liệu này.';
  static const publicPhotoLibrary = 'Album công khai';
  static const refresh = 'Làm mới';
  static const restorationNoJobs = 'Chưa có yêu cầu phục hồi ảnh.';
  static const restorationInvalidPhoto =
      'Chọn ảnh JPG hoặc PNG có dung lượng tối đa 10 MB.';
  static const restorationBasicMode = 'Phục hồi ảnh';
  static const restorationColorMode = 'Phục hồi và tô màu';
  static const restorationSubmitConsent =
      'Tôi có quyền sử dụng ảnh này và đồng ý gửi ảnh để AI xử lý.';
  static const restorationViewResult = 'Xem ảnh phục hồi';
  static const restorationAllStatuses = 'Tất cả trạng thái';
  static const restorationChoosePhoto = 'Chọn ảnh JPG/PNG';
  static const restorationNoQuota =
      'Bạn có thể xem trước ảnh. Cần thêm lượt phục hồi để gửi yêu cầu AI.';
  static const restorationCheckUpload = 'Kiểm tra lại tệp tải lên';
  static const restorationUploadVerifying =
      'Tệp đang được xác minh. Vui lòng kiểm tra lại sau.';
  static const restorationPhotoDimensions =
      'Ảnh phải có kích thước tối đa 20 megapixel.';
  static const restorationViewOriginal = 'Xem ảnh gốc';
  static const restorationCompare = 'Đối chiếu ảnh gốc và ảnh phục hồi';
  static const restorationCancelJob = 'Hủy yêu cầu phục hồi';
  static const restorationCancelPrompt =
      'Yêu cầu đang chờ sẽ được hủy và lượt đã giữ sẽ được trả lại.';
  static const restorationKeepJob = 'Giữ yêu cầu';
  static const restorationSaveOriginal = 'Lưu ảnh gốc';
  static const restorationSaveResult = 'Lưu ảnh phục hồi';
  static const restorationSaved = 'Đã lưu ảnh.';
  static const restorationSaveFailed = 'Không lưu được ảnh. Vui lòng thử lại.';
  static String restorationQuota(int limit, int consumed, int reserved) =>
      'Hạn mức: $limit · Đã dùng: $consumed · Đang giữ: $reserved';
  static String restorationComparisonPosition(int percent) =>
      '$percent% ảnh phục hồi';
  static String restorationRemaining(int count) => 'Còn $count lượt phục hồi';
  static String restorationStatus(String status) => switch (status) {
        'PENDING' => 'Đang chờ xử lý',
        'PROCESSING' => 'Đang phục hồi',
        'SAVING' => 'Đang lưu kết quả',
        'DONE' => 'Đã phục hồi',
        'FAILED' => 'Phục hồi thất bại',
        'REJECTED' => 'Bị từ chối xử lý',
        'CANCELLED' => 'Đã hủy',
        _ => 'Chưa xác định kết quả',
      };
  static String? restorationFailure(String status, String? code) =>
      switch (code) {
        'PROVIDER_NO_IMAGE' => 'Dịch vụ AI không trả về ảnh.',
        'PROVIDER_INVALID_IMAGE' => 'Dịch vụ AI trả về ảnh không hợp lệ.',
        'PROVIDER_UNAVAILABLE' => 'Dịch vụ AI tạm thời không nhận xử lý.',
        'PROVIDER_OUTCOME_UNKNOWN' =>
          'Hệ thống đang đối chiếu kết quả với dịch vụ AI.',
        'OWNER_ACCESS_CHANGED' =>
          'Quyền phục hồi ảnh đã thay đổi trước khi xử lý.',
        'PREPARATION_EXHAUSTED' =>
          'Hệ thống không chuẩn bị được ảnh để gửi xử lý.',
        _
            when code != null &&
                RegExp(r'^PROVIDER_HTTP_\d{3}$').hasMatch(code) =>
          'Dịch vụ AI chưa xử lý được ảnh. Vui lòng thử lại sau.',
        _ when status == 'FAILED' || status == 'REJECTED' =>
          'Máy chủ chưa cung cấp lý do chi tiết.',
        _ => null,
      };

  static const restorationOwnerOnly =
      'Chỉ chủ dòng họ được sử dụng phục hồi ảnh AI.';
  static const noReports = 'Bạn chưa gửi phản ánh nào.';
  static const reportWebsiteTarget =
      'Bạn đang gửi phản ánh về trang web của dòng họ.';
  static const reportMinDescription = 'Nhập ít nhất 10 ký tự.';
  static const reportConcernsOwner = 'Phản ánh liên quan đến chủ dòng họ';
  static const feedbackSent = 'Đã gửi phản ánh.';
  static const reportContentUnavailable =
      'Nội dung phản ánh không còn khả dụng.';
  static const reportReviewNote = 'Ghi chú xử lý';
  static String reportNumber(int id) => 'Phản ánh #$id';
  static const reportOutcomeTitle = 'Kết quả xử lý';
  static String reportOutcome(String code) => switch (code) {
        'ACTION_VERIFIED' => 'Đã xác minh hành động xử lý',
        'NOT_SUBSTANTIATED' => 'Chưa có căn cứ',
        'NO_VIOLATION' => 'Không phát hiện vi phạm',
        'INSUFFICIENT_INFORMATION' => 'Chưa đủ thông tin',
        _ => 'Chưa có mô tả kết quả',
      };
  static String reportStatus(String status) => switch (status) {
        'PENDING' => 'Chờ xem xét',
        'REVIEWING' => 'Đang xem xét',
        'RESOLVED' => 'Đã xử lý',
        'REJECTED' => 'Không chấp nhận',
        _ => unknownStatus,
      };
  static String reportReason(String code) => switch (code) {
        'CONTENT_INACCURACY' => 'Nội dung chưa chính xác',
        'PROFILE_INACCURACY' => 'Thông tin hồ sơ chưa chính xác',
        'DUPLICATE_PROFILE' => 'Hồ sơ trùng lặp',
        'RELATIONSHIP_INACCURACY' => 'Quan hệ chưa chính xác',
        'INVALID_RELATIONSHIP' => 'Quan hệ không hợp lệ',
        'PRIVACY_CONCERN' => 'Vấn đề quyền riêng tư',
        'INAPPROPRIATE_CONTENT' => 'Nội dung không phù hợp',
        _ => 'Lý do khác',
      };
  static const workspaceTools = 'Tiện ích dòng họ';
  static const photoLibrary = 'Thư viện di sản';
  static const albumSearch = 'Tìm album theo tên';
  static const noMatchingAlbums = 'Không có album nào khớp';
  static String albumCount(int count) => '$count album';
  static const restStepPhoto = '1. Chọn ảnh gốc';
  static const restStepMethod = '2. Cách phục hồi';
  static const restStepConfirm = '3. Xác nhận & gửi';
  static const restStepCompare = '4. Đối chiếu & tải về';
  static const restoreConsent = 'Tôi có quyền sử dụng ảnh đã chọn.';
  static const feedbackTracking =
      'Theo dõi ý kiến bạn đã gửi và kết quả xử lý.';
  static const feedbackMine = 'Phản ánh của tôi';
  static const feedbackClan = 'Phản ánh về dòng họ';
  static const feedbackTwoWays = 'Hai cách góp ý, hai luồng xử lý rõ ràng';
  static const feedbackTwoWaysHelp =
      'Phản ánh: báo thông tin cần kiểm tra, không tự sửa hồ sơ. Đề xuất chỉnh sửa: gia phả chỉ cập nhật khi quản trị viên duyệt.';
  static const feedbackWaiting = 'Ý kiến đang chờ';
  static const feedbackResolved = 'Đã có kết quả';
  static const feedbackSearch = 'Tìm theo tên hồ sơ hoặc nội dung...';
  static const feedbackAllStatuses = 'Tất cả trạng thái';
  static const feedbackNoMatch = 'Không có yêu cầu phù hợp.';
  static const feedbackNoProposals = 'Bạn chưa có đề xuất chỉnh sửa.';
  static const feedbackNoClanReports = 'Chưa có phản ánh về dòng họ.';
  static const feedbackRedacted =
      'Nội dung không khả dụng theo quyền hiện tại.';
  static const feedbackResultsIncomplete =
      'Một số dữ liệu chưa tải được. Số lượng chưa đầy đủ.';
  static const feedbackTree = 'Cây gia phả';
  static const feedbackAllTrees = 'Tất cả cây gia phả';
  static const feedbackMemberReport = 'Phản ánh hồ sơ';
  static const feedbackRelationshipReport = 'Phản ánh quan hệ';
  static const feedbackChooseRelation = 'Chọn quan hệ cần phản ánh';
  static const feedbackProposalTitle = 'Đề xuất chỉnh sửa hồ sơ';
  static const feedbackProposalSent =
      'Đã gửi đề xuất, chờ quản trị viên duyệt.';
  static const feedbackProposalNoChange = 'Hãy thay đổi ít nhất một nội dung.';
  static const feedbackCurrentValue = 'Hiện tại';
  static const feedbackProposedValue = 'Đề xuất';
  static const feedbackProposalReason = 'Lý do đề xuất';
  static const feedbackProposalPendingHelp =
      'Chỉ gửi đề xuất. Hồ sơ hiện tại không bị thay đổi.';
  static const feedbackProposalHistoricalHelp =
      'Đây là nội dung đề xuất. Ứng dụng hiện chưa hiển thị bản gốc trước khi chỉnh sửa.';
  static const feedbackSelectReason = 'Chọn lý do';
  static const feedbackPreviewChanges = 'Kiểm tra thay đổi trước khi gửi';
  static const feedbackSubmitProposal = 'Gửi đề xuất';
  static const feedbackRequired = 'Thông tin bắt buộc hoặc vượt giới hạn.';
  static const feedbackSubmitUncertain =
      'Chưa xác định được yêu cầu đã ghi nhận hay chưa. Kiểm tra danh sách trước khi gửi lại.';
  static const feedbackProposalNotAvailable =
      'Không thể gửi đề xuất cho hồ sơ này.';
  static String feedbackProposalNumber(int id) => 'Đề xuất #$id';
  static String feedbackMemberTarget(String name) => 'Hồ sơ: $name';
  static String feedbackRelationTarget(String from, String to) => '$from – $to';
  static String feedbackTargetType(String type) => switch (type) {
        'CLAN_WEBSITE' => 'Trang dòng họ',
        'FAMILY_MEMBER' => 'Hồ sơ thành viên',
        'FAMILY_RELATIONSHIP' => 'Quan hệ gia phả',
        'POST' => 'Bài viết',
        _ => memberUnknown,
      };
  static String feedbackProposalStatus(String status) => switch (status) {
        'PENDING' => 'Chờ duyệt',
        'APPROVED' => 'Đã duyệt',
        'REJECTED' => 'Từ chối',
        'CANCELLED' => 'Đã hủy',
        'DRAFT' => 'Bản nháp',
        _ => unknownStatus,
      };
  static String feedbackField(String name) => switch (name) {
        'fullName' => fullName,
        'hometown' => memberHometown,
        'biography' => memberBiography,
        _ => memberPersonalInfo,
      };
  static const feedbackProposals = 'Đề xuất chỉnh sửa';
  static const feedbackProposalHelp =
      'Gửi đề xuất từ hồ sơ thành viên khi chức năng được kết nối.';
  static const feedbackPreview = 'Soạn phản ánh';
  static const notificationSearch = 'Tìm theo tên sự kiện...';
  static const notificationAllClans = 'Tất cả dòng họ';
  static const notificationNewest = 'Mới nhất trước';
  static const notificationOldest = 'Cũ nhất trước';
  static const notificationMarkLoaded = 'Đánh dấu thông báo đã tải là đã đọc';
  static const notificationMarkAll = 'Đánh dấu tất cả đã đọc';
  static const notificationEmptyTitle = 'Bạn chưa có thông báo';
  static const notificationEmptyHint =
      'Lời nhắc sự kiện của dòng họ sẽ xuất hiện ở đây khi tới lịch.';
  static const notificationViewCalendar = 'Xem lịch sự kiện';
  static const notificationLookupFailed =
      'Một số sự kiện không còn truy cập được hoặc chưa tải được thông tin. Hãy làm mới.';
  static const notificationPartial =
      'Chỉ đếm và lọc thông báo đã tải. Tải thêm để xem các kết quả còn lại.';
  static String notificationCount(String label, int count, bool complete) =>
      '$label ($count${complete ? '' : '+'})';
  static String notificationShown(int shown, int total) =>
      'Hiển thị $shown trong $total thông báo đã tải';
  static const notificationAll = 'Tất cả';
  static const notificationUnread = 'Chưa đọc';
  static const notificationNoMatch = 'Không có thông báo phù hợp.';
  static const libraryPreview = 'Ảnh minh họa từ thư viện mẫu';
  static const familyAlbum = 'Kỷ niệm gia đình';
  static const heritageAlbum = 'Di sản dòng họ';
  static const familyMemory = 'Nghi lễ dòng họ';
  static const clanTemple = 'Nhà thờ họ';
  static const ancestralHome = 'Nhà xưa';
  static String photoCount(int count) => '$count ảnh';
  static const restorePhoto = 'Phục hồi ảnh AI';
  static const restorePhotoSubtitle = 'Chọn ảnh và nội dung cần phục hồi';
  static const chooseSamplePhoto = 'Chọn ảnh mẫu';
  static const changeSamplePhoto = 'Đổi ảnh mẫu';
  static const choosePhotoFirst = 'Chọn một ảnh để xem trước.';
  static const originalPhoto = 'Ảnh gốc';
  static const restorationGoal = 'Bạn muốn phục hồi gì?';
  static const restoreClarity = 'Làm rõ chi tiết';
  static const restoreDamage = 'Giảm vết xước';
  static const restoreColor = 'Khôi phục màu sắc';
  static const restorationUnavailable = 'Dịch vụ phục hồi ảnh đang hoàn thiện.';
  static const startRestoration = 'Bắt đầu phục hồi';
  static const noticesTitle = 'Thông báo';
  static const noticesSubtitle = 'Nhắc lịch và cập nhật sự kiện';
  static const feedbackTitle = 'Yêu cầu & phản ánh';
  static const feedbackSubtitle = 'Góp ý hoặc báo vấn đề trong dòng họ';
  static const feedbackIntro = 'Chọn chủ đề và mô tả vấn đề bạn muốn phản ánh.';
  static const feedbackTopic = 'Chủ đề';
  static const feedbackGenealogy = 'Thông tin gia phả';
  static const feedbackTechnical = 'Sự cố kỹ thuật';
  static const feedbackSuggestion = 'Góp ý khác';
  static const feedbackSubject = 'Tiêu đề';
  static const feedbackDetails = 'Nội dung phản ánh';
  static const feedbackUnavailable =
      'Tính năng tiếp nhận phản ánh đang hoàn thiện.';
  static const sendFeedback = 'Gửi phản ánh';
  static const inbox = 'Thông báo sự kiện';
  static const read = 'Đánh dấu đã đọc';
  static const noNotices = 'Chưa có thông báo.';
  static const genericReminder = 'Lời nhắc sự kiện của dòng họ';
  static const notificationRead = 'Đã đọc';
  static const notificationSent = 'Đã gửi';
  static const notificationPending = 'Đang chờ';
  static const notificationFailed = 'Gửi thất bại';
  static const anniversaryPreview = 'Xem ngày giỗ theo hồ sơ';
  static const anniversaryUnavailable =
      'Chưa có ngày giỗ phù hợp trong năm đã chọn.';
  static const anniversarySelect = 'Chọn ngày giỗ';
  static const pickDateTime = 'Chọn ngày giờ';
  static const pickTime = 'Chọn giờ';
  static const none = 'Không có';
  static const eventSaved = 'Đã lưu sự kiện.';
  static const eventPublished = 'Đã công bố sự kiện.';
  static const permissionUnknown =
      'Chưa xác nhận được quyền quản lý. Tải lại để kiểm tra.';
  static const discardTitle = 'Bỏ thay đổi?';
  static const discardBody = 'Các thay đổi chưa lưu sẽ bị bỏ.';
  static const discard = 'Bỏ thay đổi';
  static const keepEditing = 'Tiếp tục sửa';
  static const locationPrivate =
      'Địa điểm riêng tư không thể dùng khi công bố.';
  static const placeSaved = 'Đã lưu địa điểm vào dòng họ.';
  static const monthLimit =
      'Danh sách vượt giới hạn tải. Hãy lọc theo loại hoặc trạng thái.';
  static const memberUnknown = 'Hồ sơ liên quan';
  static const mapTitle = 'Bản đồ';
  static const reminderAtStart = 'Đúng giờ bắt đầu';
  static const eventStatusLabel = 'Trạng thái';
  static const placeVisibilityNote =
      'Địa điểm mới được lưu cho thành viên dòng họ (MEMBERS_ONLY).';
  static const memberPrivate =
      'Hồ sơ được lưu trữ hoặc giới hạn quyền xem, không thể công bố sự kiện liên quan.';
  static const upcoming = 'Sắp diễn ra';
  static const ongoing = 'Đang diễn ra';
  static const past = 'Đã kết thúc';
  static const upcomingWindow = 'Sự kiện sắp diễn ra trong 400 ngày tới';
  static const eventSearch = 'Tìm tên sự kiện hoặc địa điểm';
  static const placeSearchUnavailable =
      'Chưa tải đầy đủ địa điểm; vẫn có thể tìm tên sự kiện.';
  static const directions = 'Chỉ đường';
  static const notificationPreferences = 'Nhắc lịch theo loại sự kiện';
  static const noticeUnavailable =
      'Sự kiện không còn được chia sẻ hoặc bạn không còn quyền xem.';
  static const clanLookupIncomplete =
      'Chưa kiểm tra hết các dòng họ. Vui lòng thử lại.';
  static const guestEvents = 'Sự kiện chia sẻ công khai';
  static const guestNotice = 'Chỉ hiển thị sự kiện được dòng họ chọn chia sẻ.';
  static const guestInvitation = 'Dán lời mời hoặc link website dòng họ';
  static const optionalGuestCode = 'Mã truy cập (nếu có)';
  static const invalidGuestInvitation =
      'Lời mời, link hoặc mã truy cập không hợp lệ.';
  static const guestLink = 'Link website dòng họ hoặc slug';
  static const openGuestLink = 'Xem sự kiện bằng link dòng họ';
  static const invalidGuestLink = 'Link website dòng họ không hợp lệ.';
  static const guestAccessCode = 'Mã truy cập do dòng họ cấp';
  static const invalidGuestCode = 'Mã truy cập cần đúng 43 ký tự.';
  static const guestUnlock = 'Mở bằng mã truy cập';
  static const guestDenied =
      'Không thể xem website: có thể cần mã, mã đã hết hạn, bị thu hồi hoặc website không còn chia sẻ.';
  static const guestExpired =
      'Phiên xem khách đã hết hạn. Nhập mã mới để tiếp tục.';
  static const conflictReload =
      'Sự kiện đã được chỉnh sửa ở nơi khác. Tải phiên bản mới trước khi lưu lại.';
  static const reloadVersion = 'Tải bản mới, giữ nội dung đã sửa';
  static const confirmRebased =
      'Bạn đã kiểm tra phiên bản mới và muốn gửi lại nội dung đang sửa?';
  static const reviewRebased =
      'Đã tải phiên bản mới và giữ các trường bạn đã sửa. Hãy kiểm tra lại trước khi lưu.';
  static const weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
  static String monthLabel(int year, int month) => 'Tháng $month/$year';
  static String calendarDayLabel(int day, int month, int year, bool hasEvent) =>
      '${dayLabel(day, month, year)}${hasEvent ? ', $calendarHasEvent' : ''}';
  static String dayLabel(int day, int month, int year) => '$day/$month/$year';
  static String eventType(String value) => switch (value) {
        'MEMORIAL' => memorial,
        'CLAN_MEETING' => clanMeeting,
        'CLAN_ACTIVITY' => clanActivity,
        _ => otherEvent,
      };
  static String noticeStatus(String value) => switch (value) {
        'READ' => notificationRead,
        'SENT' => notificationSent,
        'PENDING' => notificationPending,
        'FAILED' => notificationFailed,
        _ => unknownStatus,
      };
  static String optionId(int id) => '#$id';
  static String reminderDefault(String event) => 'Nhắc $event';
  static String leadTime(int minutes) {
    if (minutes == 0) return reminderAtStart;
    if (minutes % 1440 == 0) return '${minutes ~/ 1440} ngày trước';
    if (minutes % 60 == 0) return '${minutes ~/ 60} giờ trước';
    return '$minutes phút trước';
  }

  static String greeting(String name) =>
      name.isEmpty ? appName : 'Xin chào, $name';
  static String treeNumber(int id) => 'Cây gia phả #$id';
  static String eventStatus(String value) => switch (value) {
        'UPCOMING' => upcoming,
        'ONGOING' => ongoing,
        'PAST' => past,
        'UNSCHEDULED' => unscheduled,
        'DRAFT' => draft,
        'PUBLISHED' => published,
        'CANCELLED' => cancelled,
        _ => unknownStatus,
      };

  // Nhóm 1: Tài khoản, OTP, Quên/Đổi mật khẩu, Hồ sơ & Tham gia dòng họ
  static const register = 'Đăng ký tài khoản';
  static const registerSubtitle =
      'Tạo tài khoản VietLineage để kết nối với dòng họ và gìn giữ gia phả.';
  static const registerAction = 'Tạo tài khoản';
  static const registerConflict =
      'Email này đã có tài khoản. Hãy đăng nhập, xác minh email hoặc chọn Quên mật khẩu.';
  static const emailServiceUnavailable =
      'Dịch vụ gửi email tạm thời không khả dụng. Vui lòng thử lại sau.';
  static const emailOtpRejected =
      'Mã OTP không hợp lệ, đã hết hạn hoặc đã được sử dụng. Hãy kiểm tra email và yêu cầu mã mới.';
  static const resetTokenRejected =
      'Phiên đặt lại mật khẩu không hợp lệ hoặc đã hết hạn. Hãy yêu cầu mã OTP mới.';
  static const otpRequestAccepted =
      'Nếu email hợp lệ và đủ điều kiện, mã OTP sẽ được gửi. Hãy kiểm tra hộp thư và thư rác.';
  static const reportTargetUnavailable =
      'Không thể phản ánh trang dòng họ này. Trang có thể chưa tồn tại, chưa được công bố hoặc bạn không có quyền truy cập.';
  static const avatarUrlTooLong =
      'Đường dẫn ảnh đại diện vượt giới hạn 255 ký tự của hệ thống.';
  static const avatarPickFailed =
      'Không thể đọc ảnh đã chọn. Hãy thử chọn lại ảnh khác.';
  static const noAccountPrompt = 'Chưa có tài khoản? Đăng ký ngay';
  static const hasAccountPrompt = 'Đã có tài khoản? Đăng nhập';
  static const fullName = 'Họ và tên';
  static const phoneOptional = 'Số điện thoại (tùy chọn)';
  static const phoneLabel = 'Số điện thoại';
  static const confirmPassword = 'Nhập lại mật khẩu';
  static const newPassword = 'Mật khẩu mới';
  static const currentPassword = 'Mật khẩu hiện tại';
  static const currentPasswordIncorrect = 'Mật khẩu hiện tại chưa đúng.';
  static const confirmNewPassword = 'Nhập lại mật khẩu mới';
  static const requiredFullName = 'Nhập họ và tên (từ 2 đến 100 ký tự).';
  static const invalidPhone = 'Nhập số điện thoại hợp lệ (9–15 chữ số).';
  static const weakPassword =
      'Mật khẩu cần 8–100 ký tự, gồm chữ hoa, chữ thường và chữ số.';
  static const passwordMismatch = 'Mật khẩu nhập lại chưa khớp.';
  static const passwordSameAsCurrent =
      'Mật khẩu mới phải khác mật khẩu hiện tại.';
  static const passwordRulesHint =
      'Từ 8–100 ký tự, có ít nhất 1 chữ hoa, 1 chữ thường và 1 chữ số.';
  static const verifyEmailTitle = 'Xác minh email';
  static String verifyEmailIntro(String email) =>
      'Nhập mã OTP 6 chữ số đã gửi tới $email để kích hoạt tài khoản.';
  static const otpCodeLabel = 'Mã xác minh OTP (6 số)';
  static const invalidOtp = 'Nhập đúng mã OTP gồm 6 chữ số.';
  static const verifyNow = 'Xác minh ngay';
  static const resendOtp = 'Gửi lại mã OTP';
  static String resendOtpIn(int seconds) => 'Gửi lại sau ${seconds}s';
  static const otpSentAgain = 'Đã gửi lại mã OTP mới tới email của bạn.';
  static const emailVerifiedSuccess =
      'Xác minh email thành công. Bạn có thể đăng nhập ngay.';
  static const forgotPassword = 'Quên mật khẩu?';
  static const forgotPasswordTitle = 'Khôi phục mật khẩu';
  static const forgotPasswordEmailHint =
      'Nhập email tài khoản để nhận mã OTP đặt lại mật khẩu.';
  static const sendResetOtp = 'Gửi mã xác minh';
  static const resetOtpStepHint =
      'Nhập mã OTP 6 chữ số nếu bạn nhận được email xác minh.';
  static const verifyResetOtp = 'Xác nhận mã OTP';
  static const resetPasswordStepHint =
      'Đặt mật khẩu mới cho tài khoản của bạn.';
  static const resetPasswordAction = 'Đặt lại mật khẩu';
  static const resetPasswordSuccess =
      'Đặt lại mật khẩu thành công. Hãy đăng nhập bằng mật khẩu mới.';
  static const passwordChangedRelogin =
      'Đổi mật khẩu thành công. Vui lòng đăng nhập lại trên thiết bị này.';
  static const emailNotVerifiedLogin =
      'Tài khoản chưa xác minh email. Vui lòng nhập mã OTP đã gửi tới email của bạn.';
  static const verifyEmailAction = 'Xác minh email ngay';
  static const googleAndroidNotRegistered =
      'Chưa đăng ký SHA-1 Android cho ứng dụng trên Google Cloud Console. Hãy kiểm tra lại OAuth Client ID cho Android.';
  static const googleLoginLabel = 'Tiếp tục với Google';
  static const googleLoginNotice =
      'Google chưa được cấu hình cho bản cài đặt này. Hãy đăng nhập bằng email và mật khẩu.';
  static const googleSignInFailed =
      'Không thể đăng nhập Google. Kiểm tra kết nối và cấu hình tài khoản rồi thử lại.';
  static const googleLinkRequired =
      'Email đã có tài khoản VietLineage. Nhập mật khẩu hiện tại để liên kết tài khoản Google.';
  static const googleLinkFailed =
      'Không thể liên kết tài khoản Google. Kiểm tra mật khẩu hoặc tài khoản liên kết hiện tại.';
  static const googleLinkAction = 'Liên kết Google';
  static const googleLinkPassword = 'Mật khẩu VietLineage hiện tại';
  static const editProfile = 'Chỉnh sửa hồ sơ';
  static const changePasswordTitle = 'Đổi mật khẩu';
  static const changePasswordNotice =
      'Sau khi đổi mật khẩu, mọi thiết bị đang đăng nhập sẽ được đăng xuất để bảo vệ tài khoản.';
  static const saveProfile = 'Lưu thay đổi';
  static const profileUpdated = 'Đã cập nhật thông tin tài khoản.';
  static const changeAvatar = 'Đổi ảnh đại diện';
  static const removeAvatar = 'Gỡ ảnh';
  static const avatarInvalidPhoto = 'Chọn ảnh JPG, PNG hoặc WebP dưới 5 MB.';
  static const emailVerifiedBadge = 'Email đã xác minh';
  static const emailUnverifiedBadge = 'Email chưa xác minh';
  static const phoneVerifiedBadge = 'SĐT đã xác minh';
  static const phoneUnverifiedBadge = 'SĐT chưa xác minh';
  static const verifyPhoneTitle = 'Xác minh số điện thoại';
  static const verifyPhoneHint =
      'Nhận mã SMS 6 chữ số để gắn và xác minh số điện thoại cho tài khoản.';
  static const sendPhoneOtp = 'Gửi mã SMS';
  static const confirmPhoneOtp = 'Xác nhận số điện thoại';
  static const phoneOtpSent = 'Đã gửi mã SMS xác minh. Kiểm tra tin nhắn.';
  static const phoneVerifiedSuccess = 'Đã xác minh số điện thoại thành công.';
  static const phoneVerificationUnavailable =
      'Dịch vụ gửi tin nhắn SMS xác minh chưa được kích hoạt trên máy chủ.';
  static const phoneAlreadyUsed =
      'Số điện thoại này đã được xác minh cho một tài khoản khác.';
  static const accountSecuritySection = 'Bảo mật & thông tin';
  static const notUpdated = 'Chưa cập nhật';
  static const joinClan = 'Tham gia dòng họ';
  static const joinByInviteTitle = 'Tham gia bằng mã mời';
  static const joinByInviteHint =
      'Nhập mã mời do Chủ dòng họ gửi tới email của bạn.';
  static const inviteCodeLabel = 'Mã mời dòng họ';
  static const invalidInviteCode = 'Nhập mã mời hợp lệ (6–32 ký tự chữ/số).';
  static const lookupInvite = 'Kiểm tra mã mời';
  static const acceptInvite = 'Chấp nhận lời mời';
  static const declineInvite = 'Từ chối';
  static const declineInviteConfirmTitle = 'Từ chối lời mời dòng họ?';
  static const declineInviteConfirmBody =
      'Bạn sẽ không tham gia dòng họ này. Nếu đổi ý sau, Chủ dòng họ sẽ cần gửi lời mời mới.';
  static const myPendingInvitations = 'Lời mời dành cho bạn';
  static const noPendingInvitations = 'Hiện chưa có lời mời nào đang chờ.';
  static String inviteClanLabel(int clanId) => 'Dòng họ #$clanId';
  static String inviteCodeDisplay(String code) => 'Mã mời: $code';
  static const inviteCodeNotFound =
      'Không tìm thấy lời mời với mã này. Hãy kiểm tra lại từng ký tự.';
  static const inviteNotForAccount =
      'Lời mời này không dành cho tài khoản hiện tại.';
  static const inviteAlreadyHandled =
      'Bạn đã thuộc dòng họ này hoặc lời mời đã được xử lý/hết hạn.';
  static const inviteDeclined = 'Đã từ chối lời mời.';
  static const inviteAccepted = 'Đã tham gia dòng họ thành công.';
  static String invitationStatus(String value) => switch (value) {
        'PENDING' => 'Đang chờ phản hồi',
        'ACCEPTED' => 'Đã tham gia',
        'DECLINED' => 'Đã từ chối',
        'EXPIRED' => 'Đã hết hạn',
        'CANCELLED' => 'Đã thu hồi',
        _ => unknownStatus,
      };

  // Nhóm 2: Cây gia phả, Thành viên, Xưng hô, Tư liệu & Chia sẻ hồ sơ
  static const openFamilyTreeHint = 'Nhấn để mở sơ đồ gia phả & tra cứu';
  static const graphModeDiagram = 'Sơ đồ cây';
  static const graphModeList = 'Theo đời';
  static const graphModeBranches = 'Theo chi';
  static const graphFamilyView = 'Xem theo thành viên';
  static const branchGraphChanged =
      'Cây gia phả vừa thay đổi. Đã tải lại tổng quan, hãy mở lại chi.';
  static const graphMoreBranchRoots = 'Tải thêm chi';
  static const graphBranchEmpty = 'Chưa có chi trong phần cây đang xem.';
  static const graphBranchLimit =
      'Chọn một chi để mở rộng, hoặc chạm vào thành viên để tải thêm người.';
  static const graphMoreChildren = 'Tải thêm con';
  static const graphMorePartners = 'Tải thêm phối ngẫu';
  static String graphBranchAction(String name, bool expanded) =>
      expanded ? 'Thu gọn $name' : 'Mở rộng $name';
  static const graphDirectionFamily = 'Toàn gia đình';
  static const graphDirectionAncestors = 'Tổ tiên';
  static const graphDirectionDescendants = 'Hậu duệ';
  static const graphDepthLabel = 'Độ sâu hiển thị';
  static const graphScopeHint =
      'Chạm vào một người, chọn "Đặt làm trung tâm" để xem tổ tiên hoặc hậu duệ.';
  static String graphDepthValue(int depth) => '$depth đời';
  static String generationTitle(int generation) => 'Đời $generation';
  static String generationOrdinal(int generation) => 'Đời thứ $generation';
  static String generationCount(int count) => '$count thành viên';
  static String treeMemberCount(int nodes, int edges) =>
      '$nodes thành viên · $edges liên kết';
  static const graphLegendToggle = 'Chú thích sơ đồ gia phả';
  static const graphLegendBloodline = 'Huyết thống';
  static const graphLegendAdoptive = 'Con nuôi';
  static const graphLegendMarriage = 'Hôn nhân';
  static const graphLegendReference = 'Thẻ tham chiếu';
  static const referenceOtherBranch = 'Thẻ đầy đủ ở nhánh khác';
  static const referenceTapHint = 'Chạm để về thẻ chính';
  static String referenceSpouseOf(String? gender, String name) {
    final role = switch (gender) {
      'FEMALE' => 'Vợ',
      'MALE' => 'Chồng',
      _ => 'Bạn đời',
    };
    return '$role của $name';
  }

  static String referenceChildOf(String name) => 'Con của $name';
  static String referenceBeside(String name) => 'Ở cạnh $name';
  static const archivedShortBadge = 'Lưu trữ';
  static const emptyTreeGraph =
      'Cây gia phả này chưa có thành viên nào để hiển thị.';
  static const graphLimitNotice =
      'Sơ đồ đang hiển thị một phần phạm vi để tối ưu hiệu năng. Hãy chọn người trung tâm hoặc tăng độ sâu.';
  static const focusOnMember = 'Đặt làm trung tâm';
  static const clearFocusMember = 'Xem toàn cây';
  static const viewMemberDetail = 'Xem hồ sơ chi tiết';
  static const zoomInTooltip = 'Phóng to';
  static const zoomOutTooltip = 'Thu nhỏ';
  static const resetZoomTooltip = 'Căn giữa sơ đồ';
  static const searchMembersTitle = 'Tìm thành viên gia phả';
  static const searchMembersHint = 'Nhập tên, tên thường gọi hoặc quê quán';
  static const clearSearchTooltip = 'Xóa nội dung tìm kiếm';
  static const searchMembersEmpty =
      'Không tìm thấy thành viên nào phù hợp trong cây gia phả này.';
  static const searchMembersStart =
      'Nhập tên hoặc chọn bộ lọc để tra cứu thành viên trong cây gia phả.';
  static const filterAll = 'Tất cả';
  static const genderLabel = 'Giới tính';
  static const genderMale = 'Nam';
  static const genderFemale = 'Nữ';
  static const genderOther = 'Khác';
  static const genderUnknown = 'Chưa rõ';
  static String genderDisplay(String? value) => switch (value) {
        'MALE' => genderMale,
        'FEMALE' => genderFemale,
        'OTHER' => genderOther,
        _ => genderUnknown,
      };
  static const lifeAlive = 'Còn sống';
  static const lifeDeceased = 'Đã mất';
  static const lifeMissing = 'Mất tích';
  static const lifeUnknown = 'Chưa rõ';
  static String lifeStatusDisplay(String? value) => switch (value) {
        'ALIVE' => lifeAlive,
        'DECEASED' => lifeDeceased,
        'MISSING' => lifeMissing,
        _ => lifeUnknown,
      };
  static const visibilityLabel = 'Quyền hiển thị';
  static const visibilityMembersOnly = 'Thành viên dòng họ';
  static const visibilityRestricted = 'Giới hạn (Quản trị)';
  static String visibilityDisplay(String? value) => switch (value) {
        'RESTRICTED' => visibilityRestricted,
        _ => visibilityMembersOnly,
      };
  static const memberDetailTitle = 'Hồ sơ thành viên';
  static const memberTabOverview = 'Thông tin';
  static const memberTabEvidence = 'Tư liệu';
  static const memberPersonalInfo = 'Thông tin cá nhân';
  static const memberFamilyLinks = 'Quan hệ gia đình';
  static const memberParents = 'Cha / Mẹ';
  static const memberPartners = 'Vợ / Chồng / Bạn đời';
  static const memberChildren = 'Con cái';
  static const memberNoLinks = 'Chưa ghi nhận liên kết trong sơ đồ hiện tại.';
  static const memberBirthDate = 'Ngày sinh';
  static const memberBirthYear = 'Năm sinh';
  static const memberDeathDate = 'Ngày mất';
  static const memberDeathYear = 'Năm mất';
  static const memberDeathAnniversary = 'Ngày giỗ';
  static const memberHometown = 'Quê quán';
  static const memberBiography = 'Tiểu sử';
  static const memberOtherNames = 'Tên gọi khác';
  static const memberArchivedBadge = 'Hồ sơ đã lưu trữ';
  static const memberUnknownNameBadge = 'Chưa rõ họ tên';
  static const selectMemberPrompt = 'Chọn thành viên';
  static const kinshipTitle = 'Tra cứu xưng hô';
  static const kinshipSubtitle =
      'Chọn hai thành viên trong cây gia phả để tính cách xưng hô chuẩn vùng miền.';
  static const kinshipPersonA = 'Người thứ nhất (A)';
  static const kinshipPersonB = 'Người thứ hai (B)';
  static const kinshipSwap = 'Đổi vai A và B';
  static const kinshipVocabularyLabel = 'Vùng miền xưng hô';
  static const kinshipNorth = 'Miền Bắc';
  static const kinshipCentral = 'Miền Trung';
  static const kinshipSouth = 'Miền Nam';
  static const kinshipJuniorLabel = 'Xưng hô bề dưới';
  static const kinshipChau = 'Cháu';
  static const kinshipCon = 'Con';
  static const kinshipLookupAction = 'Tra cứu xưng hô';
  static const kinshipSamePerson =
      'Hãy chọn hai thành viên khác nhau để tra cứu.';
  static const kinshipNeedBoth = 'Hãy chọn đủ cả hai thành viên.';
  static String kinshipCallsLine(String a, String b) => '$a gọi $b là:';
  static const kinshipNoRelation =
      'Không tìm thấy đường liên hệ huyết thống hoặc hôn nhân giữa hai thành viên này.';
  static const kinshipPathTitle = 'Chuỗi liên hệ';
  static const kinshipMissingFacts = 'Thông tin còn thiếu để xác định rõ hơn:';
  static String kinshipMissingFact(String fact) => '• $fact';
  static const evidenceEmpty = 'Thành viên này chưa có tư liệu nguồn đính kèm.';
  static const evidenceOpenLink = 'Mở liên kết nguồn';
  static const evidenceDownloadFile = 'Mở tệp đính kèm';
  static const evidenceOpeningFile = 'Đang lấy liên kết tải an toàn...';
  static const evidenceOpenFailed =
      'Không mở được liên kết tư liệu trên thiết bị này.';
  static const evidenceVerifiedFile = 'Có tệp xác thực';
}

String displayError(Object error) =>
    error is AppFailure ? error.message : AppStrings.unknownError;
