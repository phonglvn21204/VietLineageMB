import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../api_client/api_error.dart';
import '../../domain/failure.dart';
import '../../domain/models.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/account_mapper.dart';
import '../mappers/json_reader.dart';

class RestAuthRepository implements AuthRepository {
  RestAuthRepository(this.api);
  final ApiClient api;

  @override
  Future<Account?> restore() async {
    if (!await api.loadSession()) return null;
    try {
      return decodeAccount(jsonObject(await api.get(ApiEndpoints.account)));
    } on ApiError catch (error) {
      if (error.status == 401) {
        await api.clearSession();
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<Account> login(String email, String password) async {
    try {
      final data = jsonObject(await api.publicPost(ApiEndpoints.login, {
        'email': email.trim(),
        'password': password,
      }));
      final account = decodeAccount(jsonObject(data['user']));
      await api.setSession(TokenPair.fromJson(data));
      return account;
    } on ApiError catch (error) {
      // Backend only returns 403 on /auth/login when the account exists with a
      // valid password but emailVerified is still false.
      if (error.status == 403) {
        throw const EmailVerificationRequiredFailure(
          AppStrings.emailNotVerifiedLogin,
        );
      }
      rethrow;
    }
  }

  @override
  Future<void> logout() => api.logout();
}
