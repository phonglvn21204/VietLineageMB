import '../models/account.dart';

abstract interface class AuthRepository {
  Future<Account?> restore();
  Future<Account> login(String email, String password);
  Future<void> logout();
}
