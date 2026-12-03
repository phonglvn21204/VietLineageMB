import 'package:dio/dio.dart';
import '../domain/failure.dart';
export '../domain/failure.dart' show displayError;

class ApiError extends AppFailure {
  const ApiError(super.message, {this.status, this.code});
  final int? status;
  final String? code;

  factory ApiError.fromDio(DioException error) {
    final status = error.response?.statusCode;
    final body = error.response?.data;
    final code = body is Map ? body['errorCode']?.toString() : null;
    final message = switch (status) {
      400 => 'Thông tin chưa hợp lệ. Vui lòng kiểm tra lại.',
      401 => 'Thông tin đăng nhập không đúng hoặc phiên đã hết hạn.',
      403 => 'Bạn không có quyền thực hiện thao tác này.',
      404 => 'Không tìm thấy dữ liệu.',
      409 => 'Dữ liệu đã thay đổi. Vui lòng tải lại.',
      429 => 'Quá nhiều yêu cầu. Vui lòng thử lại sau.',
      null => 'Không kết nối được máy chủ. Kiểm tra mạng và địa chỉ API.',
      _ => 'Máy chủ chưa xử lý được yêu cầu. Vui lòng thử lại.',
    };
    return ApiError(message, status: status, code: code);
  }

  @override
  String toString() => message;
}

