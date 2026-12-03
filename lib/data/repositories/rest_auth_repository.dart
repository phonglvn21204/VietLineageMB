import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../api_client/api_error.dart';
import '../../domain/models.dart';
import '../../domain/repositories/auth_repository.dart';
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
    final data = jsonObject(await api.publicPost(ApiEndpoints.login, {
      'email': email.trim(),
      'password': password,
    }));
    final account = decodeAccount(jsonObject(data['user']));
    await api.setSession(TokenPair.fromJson(data));
    return account;
  }

  @override
  Future<void> logout() => api.logout();
}
