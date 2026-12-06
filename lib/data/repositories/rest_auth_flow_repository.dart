import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../domain/models/account.dart';
import '../../domain/models/invitation.dart';
import '../../domain/models/token_pair.dart';
import '../../domain/repositories/auth_flow_repository.dart';
import '../mappers/account_mapper.dart';
import '../mappers/invitation_mapper.dart';
import '../mappers/json_reader.dart';

class RestAuthFlowRepository implements AuthFlowRepository {
  RestAuthFlowRepository(this.api);

  final ApiClient api;

  @override
  Future<Account> register({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) async {
    final trimmedPhone = phone?.trim();
    final data = jsonObject(await api.publicPost(ApiEndpoints.register, {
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
    await api.publicPost(ApiEndpoints.verifyEmail, {
      'email': email.trim().toLowerCase(),
      'otp': otp.trim(),
    });
  }

  @override
  Future<void> resendVerificationOtp({required String email}) async {
    await api.publicPost(ApiEndpoints.resendVerificationOtp, {
      'email': email.trim().toLowerCase(),
    });
  }

  @override
  Future<void> forgotPassword({required String email}) async {
    await api.publicPost(ApiEndpoints.forgotPassword, {
      'email': email.trim().toLowerCase(),
    });
  }

  @override
  Future<ResetOtpSession> verifyResetOtp({
    required String email,
    required String otp,
  }) async {
    final data = jsonObject(await api.publicPost(ApiEndpoints.verifyResetOtp, {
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
    await api.publicPost(ApiEndpoints.resetPassword, {
      'resetToken': resetToken,
      'newPassword': newPassword,
    });
  }

  @override
  Future<Account> loginWithGoogle(String idToken) async {
    final data = jsonObject(await api.publicPost(ApiEndpoints.googleLogin, {
      'idToken': idToken,
    }));
    final account = decodeAccount(jsonObject(data['user']));
    await api.setSession(TokenPair.fromJson(data));
    return account;
  }

  @override
  Future<Account> linkGoogleAccount({
    required String idToken,
    required String currentPassword,
  }) async {
    final data = jsonObject(await api.publicPost(ApiEndpoints.googleLink, {
      'idToken': idToken,
      'currentPassword': currentPassword,
    }));
    final account = decodeAccount(jsonObject(data['user']));
    await api.setSession(TokenPair.fromJson(data));
    return account;
  }
}
