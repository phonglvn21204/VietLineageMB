import 'package:dio/dio.dart';
import '../domain/failure.dart';
import '../shared_ui/constants/app_strings.dart';

class ApiError extends AppFailure {
  const ApiError(super.message, {this.status, this.code});
  final int? status;
  final String? code;

  static String messageForStatus(
    int? status,
    String? code, {
    String fallback = AppStrings.serverError,
  }) =>
      switch ((status, code)) {
        (503, 'WEBSITE_SHARING_UNAVAILABLE') =>
          AppStrings.websiteSharingUnavailable,
        (400, _) => AppStrings.badRequest,
        (401, _) => AppStrings.unauthorized,
        (403, _) => AppStrings.forbidden,
        (404, _) => AppStrings.notFound,
        (409, _) => AppStrings.conflict,
        (429, _) => AppStrings.rateLimit,
        (null, _) => fallback,
        _ => fallback,
      };

  factory ApiError.fromDio(DioException error) {
    final status = error.response?.statusCode;
    final body = error.response?.data;
    final code = body is Map ? body['errorCode']?.toString() : null;
    final message = status == null
        ? AppStrings.networkError
        : messageForStatus(status, code);
    return ApiError(message, status: status, code: code);
  }

  @override
  String toString() => message;
}
