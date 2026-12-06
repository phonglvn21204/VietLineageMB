import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../api_client/api_error.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../../domain/models/account.dart';
import '../../domain/repositories/google_identity_provider.dart';
import '../../domain/models/invitation.dart';
import '../../domain/models/token_pair.dart';
import '../../domain/repositories/auth_flow_repository.dart';
import '../mappers/account_mapper.dart';
import '../mappers/invitation_mapper.dart';
import '../mappers/json_reader.dart';

class RestAuthFlowRepository implements AuthFlowRepository {
  RestAuthFlowRepository(this.api);

  final ApiClient api;

  Future<dynamic> _authPost(String path, Map<String, dynamic> body) async {
    try {
      return await api.publicPost(path, body);
    } on ApiError catch (error) {
      final message = switch ((path, error.status)) {
        (ApiEndpoints.register, 409) => AppStrings.registerConflict,
        (ApiEndpoints.verifyEmail, 400) ||
        (ApiEndpoints.verifyResetOtp, 400) =>
          AppStrings.emailOtpRejected,
        (ApiEndpoints.resetPassword, 400) => AppStrings.resetTokenRejected,
        (_, 503) => AppStrings.emailServiceUnavailable,
        _ => null,
      };
      if (message == null) rethrow;
      throw ApiError(message, status: error.status, code: error.code);
    }
  }

  @override
  Future<Account> register({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) async {
    final trimmedPhone = phone?.trim();
    final data = jsonObject(await _authPost(ApiEndpoints.register, {
      'fullName': fullName.trim(),
      'email': email.trim().toLowerCase(),
      'password': password,
      if (trimmedPhone != null && trimmedPhone.isNotEmpty)
        'phone': trimmedPhone,
    }));
    return decodeAccount(data);
  }

  @override
  Future<void> verifyEmail({
    required String email,
    required String otp,
  }) async {
    await _authPost(ApiEndpoints.verifyEmail, {
      'email': email.trim().toLowerCase(),
      'otp': otp.trim(),
    });
  }

  @override
  Future<void> resendVerificationOtp({required String email}) async {
    await _authPost(ApiEndpoints.resendVerificationOtp, {
      'email': email.trim().toLowerCase(),
    });
  }

  @override
  Future<void> forgotPassword({required String email}) async {
    await _authPost(ApiEndpoints.forgotPassword, {
      'email': email.trim().toLowerCase(),
    });
  }

  @override
  Future<ResetOtpSession> verifyResetOtp({
    required String email,
    required String otp,
  }) async {
    final data = jsonObject(await _authPost(ApiEndpoints.verifyResetOtp, {
      'email': email.trim().toLowerCase(),
      'otp': otp.trim(),
    }));
    return decodeResetOtpSession(data);
  }

  @override
  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    await _authPost(ApiEndpoints.resetPassword, {
      'resetToken': resetToken,
      'newPassword': newPassword,
    });
  }

  @override
  Future<Account> loginWithGoogle(String idToken) async {
    try {
      final data = jsonObject(await api.publicPost(ApiEndpoints.googleLogin, {
        'idToken': idToken,
      }));
      final account = decodeAccount(jsonObject(data['user']));
      await api.setSession(TokenPair.fromJson(data));
      return account;
    } on ApiError catch (error) {
      if (error.code == 'GOOGLE_ACCOUNT_LINK_REQUIRED') {
        throw const GoogleAccountLinkRequired();
      }
      throw ApiError(AppStrings.googleSignInFailed,
          status: error.status, code: error.code);
    }
  }

  @override
  Future<Account> linkGoogleAccount({
    required String idToken,
    required String currentPassword,
  }) async {
    try {
      final data = jsonObject(await api.publicPost(ApiEndpoints.googleLink, {
        'idToken': idToken,
        'currentPassword': currentPassword,
      }));
      final account = decodeAccount(jsonObject(data['user']));
      await api.setSession(TokenPair.fromJson(data));
      return account;
    } on ApiError catch (error) {
      throw ApiError(AppStrings.googleLinkFailed,
          status: error.status, code: error.code);
    }
  }
}
