import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/auth_controller.dart';
import 'package:vietlineage_mobile/domain/models.dart';
import 'package:vietlineage_mobile/domain/repositories.dart';

class FakeAuth implements AuthRepository {
  Account? account;
  @override
  Future<Account?> restore() async => account;
  @override
  Future<Account> login(String email, String password) async => account = Account(
    id: 1, email: email, fullName: 'Test', emailVerified: true, phoneVerified: false);
  @override
  Future<void> logout() async { account = null; }
}

void main() {
  test('restore, login, and logout drive session state', () async {
    final auth = AuthController(FakeAuth());
    await auth.restore();
    expect(auth.status, SessionStatus.signedOut);
    await auth.login('test@example.com', 'test-password');
    expect(auth.status, SessionStatus.signedIn);
    expect(auth.account?.id, 1);
    await auth.logout();
    expect(auth.status, SessionStatus.signedOut);
    expect(auth.account, isNull);
    auth.dispose();
  });
}
