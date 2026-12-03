import '../../domain/failure.dart';

/// Central source for Vietnamese UI copy, validation, and safe error messages.
abstract final class AppStrings {
  static const appName = 'VietLineage';
  static const tagline = 'Gìn giữ cội nguồn, kết nối thế hệ';
  static const login = 'Đăng nhập';
  static const loginAgain = 'Đăng nhập lại';
  static const email = 'Email';
  static const password = 'Mật khẩu';
  static const togglePassword = 'Hiện/ẩn mật khẩu';
  static const invalidEmail = 'Nhập email hợp lệ';
  static const requiredPassword = 'Nhập mật khẩu';
  static const logout = 'Đăng xuất';
  static const restoreFailed = 'Không thể khôi phục phiên.';
  static const logoutWarning = 'Không xác nhận được đăng xuất với máy chủ hoặc bộ nhớ thiết bị.';
  static const sessionExpired = 'Phiên đăng nhập đã hết hạn.';
  static const sessionExpiredLogin = 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';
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
  static const unauthorized = 'Thông tin đăng nhập không đúng hoặc phiên đã hết hạn.';
  static const forbidden = 'Bạn không có quyền thực hiện thao tác này.';
  static const notFound = 'Không tìm thấy dữ liệu.';
  static const conflict = 'Dữ liệu đã thay đổi. Vui lòng tải lại.';
  static const rateLimit = 'Quá nhiều yêu cầu. Vui lòng thử lại sau.';
  static const networkError = 'Không kết nối được máy chủ. Kiểm tra mạng và địa chỉ API.';
  static const serverError = 'Máy chủ chưa xử lý được yêu cầu. Vui lòng thử lại.';
  static const invalidResponse = 'Phản hồi máy chủ không hợp lệ.';
  static const rejected = 'Máy chủ từ chối yêu cầu.';
  static const scopeMismatch = 'Dữ liệu không thuộc dòng họ đang chọn. Vui lòng tải lại.';
  static const draft = 'Bản nháp';
  static const published = 'Đã công bố';
  static const cancelled = 'Đã hủy';
  static const unknownStatus = 'Chưa xác định';
  static const confirm = 'Xác nhận';
  static const cancel = 'Hủy';
  static const saveSuccess = 'Lưu dữ liệu thành công';
  static const confirmDelete = 'Bạn có chắc chắn muốn xóa?';

  static String greeting(String name) => name.isEmpty ? appName : 'Xin chào, $name';
  static String treeNumber(int id) => 'Cây gia phả #$id';
  static String eventStatus(String value) => switch (value) {
    'DRAFT' => draft,
    'PUBLISHED' => published,
    'CANCELLED' => cancelled,
    _ => unknownStatus,
  };
}

String displayError(Object error) =>
    error is AppFailure ? error.message : AppStrings.unknownError;
