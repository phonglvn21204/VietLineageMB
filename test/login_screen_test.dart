import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vietlineage_mobile/application/auth/auth_controller.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/account.dart';
import 'package:vietlineage_mobile/domain/models/invitation.dart';
import 'package:vietlineage_mobile/domain/repositories/auth_flow_repository.dart';
import 'package:vietlineage_mobile/domain/repositories/auth_repository.dart';
import 'package:vietlineage_mobile/domain/repositories/google_identity_provider.dart';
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
  for (final width in [320.0, 393.0]) {
    for (final scale in [1.0, 2.5]) {
      testWidgets('login banner and keyboard at $width dp, scale $scale', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewInsets);
        final auth = AuthController(TestAuthRepository());
        addTearDown(auth.dispose);
        await auth.restore();
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: auth,
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: const LoginScreen(),
            ),
          ),
        );
        final banner = find.byKey(LoginScreen.bannerKey);
        expect(banner, findsOneWidget);
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();
        expect(banner, findsNothing);
        final button = find.widgetWithText(FilledButton, AppStrings.login);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        expect(button.hitTestable(), findsOneWidget);
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.invalidEmail), findsOneWidget);
        expect(find.text(AppStrings.requiredPassword), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('small screen can scroll and validates empty login', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final auth = AuthController(TestAuthRepository());
    addTearDown(auth.dispose);
    await auth.restore();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: auth,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    final button = find.widgetWithText(FilledButton, AppStrings.login);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.invalidEmail), findsOneWidget);
    expect(find.text(AppStrings.requiredPassword), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('login uses light status bar icons and unfocuses on tap outside',
      (tester) async {
    final auth = AuthController(TestAuthRepository());
    addTearDown(auth.dispose);
    await auth.restore();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: auth,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
    );
    expect(region.value.statusBarIconBrightness, Brightness.light);

    final emailField = find.byType(TextFormField).first;
    await tester.tap(emailField);
    await tester.pump();
    final emailEditable = tester.widget<EditableText>(
      find.descendant(of: emailField, matching: find.byType(EditableText)),
    );
    expect(emailEditable.focusNode.hasFocus, isTrue);

    await tester.tap(find.text(AppStrings.welcomeBack));
    await tester.pump();
    expect(emailEditable.focusNode.hasFocus, isFalse);
  });

  testWidgets('unverified login 403 offers immediate Verify Email button', (
    tester,
  ) async {
    final auth = AuthController(_UnverifiedAuthRepository());
    addTearDown(auth.dispose);
    await auth.restore();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: auth,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'newuser@example.com');
    await tester.enterText(fields.at(1), 'Password1');
    final loginBtn = find.widgetWithText(FilledButton, AppStrings.login);
    await tester.ensureVisible(loginBtn);
    await tester.tap(loginBtn);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.emailNotVerifiedLogin), findsOneWidget);
    expect(find.text(AppStrings.verifyEmailAction), findsOneWidget);
  });

  testWidgets('Google sign-in link dialog submits password cleanly', (
    tester,
  ) async {
    final flow = _StubGoogleAuthFlow(requireLink: true);
    final google = _StubGoogleProvider('fake-google-id-token');
    final auth = AuthController(
      TestAuthRepository(),
      authFlow: flow,
      googleProvider: google,
    );
    addTearDown(auth.dispose);
    await auth.restore();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: auth,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    final googleBtn = find.text(AppStrings.googleLoginLabel);
    expect(googleBtn, findsOneWidget);
    await tester.ensureVisible(googleBtn);
    await tester.tap(googleBtn);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'MyPassword1',
    );
    await tester.tap(
      find.widgetWithText(FilledButton, AppStrings.googleLinkAction),
    );
    await tester.pumpAndSettle();

    expect(flow.linkedPassword, 'MyPassword1');
    expect(auth.status, SessionStatus.signedIn);
    expect(auth.account?.email, 'google@example.com');
    expect(tester.takeException(), isNull);
  });
}

class _UnverifiedAuthRepository extends TestAuthRepository {
  @override
  Future<Account> login(String email, String password) async {
    throw const EmailVerificationRequiredFailure(
      AppStrings.emailNotVerifiedLogin,
    );
  }
}

class _StubGoogleProvider implements GoogleIdentityProvider {
  _StubGoogleProvider(this.token);
  final String? token;

  @override
  bool get available => true;

  @override
  Future<String?> requestIdToken() async => token;
}

class _StubGoogleAuthFlow implements AuthFlowRepository {
  _StubGoogleAuthFlow({required this.requireLink});
  final bool requireLink;
  String? linkedPassword;

  static const _account = Account(
    id: 99,
    email: 'google@example.com',
    fullName: 'Google User',
    emailVerified: true,
    phoneVerified: false,
  );

  @override
  Future<Account> loginWithGoogle(String idToken) async {
    if (requireLink) {
      throw const GoogleAccountLinkRequired();
    }
    return _account;
  }

  @override
  Future<Account> linkGoogleAccount({
    required String idToken,
    required String currentPassword,
  }) async {
    linkedPassword = currentPassword;
    return _account;
  }

  @override
  Future<void> forgotPassword({required String email}) async {}

  @override
  Future<Account> register({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> resendVerificationOtp({required String email}) async {}

  @override
  Future<void> resetPassword(
      {required String resetToken, required String newPassword}) async {}

  @override
  Future<void> verifyEmail(
      {required String email, required String otp}) async {}

  @override
  Future<ResetOtpSession> verifyResetOtp(
          {required String email, required String otp}) =>
      throw UnimplementedError();
}
