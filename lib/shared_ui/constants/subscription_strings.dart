abstract final class SubscriptionStrings {
  static const title = 'Gói dịch vụ';
  static const intro = 'Hạn mức cây gia phả, hồ sơ và phục hồi ảnh AI';
  static const current = 'Gói hiện tại của dòng họ';
  static const usage = 'Mức đã dùng';
  static const catalog = 'Các gói đang bán';
  static const catalogHint =
      'Thanh toán một lần, không tự gia hạn. Giá và quyền lợi do VietLineage cung cấp.';
  static const orders = 'Đơn mua gói của dòng họ';
  static const orderHint = '20 đơn gần nhất, kể cả đơn do chủ trước tạo.';
  static const noOrders = 'Chưa có đơn mua gói';
  static const noPlans = 'Chưa có gói đang bán';
  static const ownerOnly =
      'Chỉ chủ dòng họ được xem mức đã dùng và quản lý mua gói.';
  static const pending =
      'Đang có đơn chờ thanh toán. Hãy kiểm tra hoặc hủy đơn trước.';
  static const differentPlan = 'Đổi gói sau khi gói hiện tại hết hạn.';
  static const buy = 'Mua gói này';
  static const renew = 'Gia hạn gói này';
  static const check = 'Kiểm tra trạng thái';
  static const cancelOrder = 'Hủy đơn';
  static const cancelPeriod = 'Hẹn hủy khi hết hạn';
  static const uncertain =
      'Chưa xác định được kết quả tạo đơn. Tải lại danh sách; nếu cần, thử lại đúng gói đã chọn.';
  static const unavailable =
      'Chưa có thông tin thanh toán hợp lệ. Hãy kiểm tra lại đơn.';
  static const payment = 'Thanh toán gói dịch vụ';
  static const paymentNote =
      'Gói chỉ được kích hoạt khi máy chủ xác nhận thanh toán hợp lệ.';
  static const sandbox = 'SANDBOX — chỉ kiểm thử, không chuyển tiền thật.';
  static const expired = 'Đơn đã hết hạn thanh toán.';
  static const vnpay = 'Mở cổng VNPay';
  static const cancelHint =
      'Quyền lợi đã thanh toán vẫn giữ đến hết kỳ; đơn chờ thanh toán có thể bị hủy.';
  static const rules = 'Quy tắc gói dịch vụ';
  static const rulesData = [
    (
      'Khi nào gói được kích hoạt?',
      'Sau khi VietLineage nhận xác nhận thanh toán hợp lệ. Thanh toán lệch tiền hoặc đến muộn chuyển sang đối soát thủ công.'
    ),
    (
      'Gia hạn và đổi gói',
      'Gia hạn cùng gói nối tiếp kỳ đang dùng. Không đổi gói khi kỳ hiện tại chưa hết hạn.'
    ),
    (
      'Khi gói hết hạn',
      'Quay về hạn mức miễn phí. Dữ liệu vẫn được giữ; vượt hạn mức chỉ chặn tạo mới.'
    ),
  ];
  static String status(String value) => switch (value) {
        'PENDING' => 'Chờ thanh toán',
        'PAID' => 'Đã thanh toán',
        'CANCELLED' => 'Đã hủy',
        'EXPIRED' => 'Hết hạn thanh toán',
        'PAYMENT_REVIEW' => 'Đang đối soát',
        _ => 'Chưa xác định',
      };
}
