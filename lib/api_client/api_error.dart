import 'package:dio/dio.dart';
import '../domain/failure.dart';
import '../shared_ui/constants/app_strings.dart';

class ApiError extends AppFailure {
  const ApiError(super.message, {this.status, this.code});
  final int? status;
  final String? code;

  factory ApiError.fromDio(DioException error) {
    final status = error.response?.statusCode;
    final body = error.response?.data;
    final code = body is Map ? body['errorCode']?.toString() : null;
    final message = switch (status) {
      400 => AppStrings.badRequest,
      401 => AppStrings.unauthorized,
      403 => AppStrings.forbidden,
      404 => AppStrings.notFound,
      409 => AppStrings.conflict,
      429 => AppStrings.rateLimit,
      null => AppStrings.networkError,
      _ => AppStrings.serverError,
    };
    return ApiError(message, status: status, code: code);
  }

  @override
  String toString() => message;
}

