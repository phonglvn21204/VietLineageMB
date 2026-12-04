import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vietlineage_mobile/application/auth/auth_controller.dart';
import 'package:vietlineage_mobile/domain/models/account.dart';
import 'package:vietlineage_mobile/domain/repositories/auth_repository.dart';
import 'package:vietlineage_mobile/presentation/auth/screens/login_screen.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

class TestAuthRepository implements AuthRepository {
  @override
  Future<Account?> restore() async => null;
  @override
  Future<Account> login(String email, String password) async =>
    throw StateError('Invalid test input must not be submitted');
  @override
  Future<void> logout() async {}
}

void main() {
  testWidgets('small screen can scroll and validates empty login', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final auth = AuthController(TestAuthRepository());
    addTearDown(auth.dispose);
    await auth.restore();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: auth, child: const MaterialApp(home: LoginScreen())));
    final button = find.widgetWithText(FilledButton, AppStrings.login);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.invalidEmail), findsOneWidget);
    expect(find.text(AppStrings.requiredPassword), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
