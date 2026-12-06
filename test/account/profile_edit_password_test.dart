import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:vietlineage_mobile/api_client/api_config.dart';
import 'package:vietlineage_mobile/app/app_routes.dart';
import 'package:vietlineage_mobile/application/account/profile_controller.dart';
import 'package:vietlineage_mobile/application/auth/auth_controller.dart';
import 'package:vietlineage_mobile/data/repositories/rest_account_repository.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/account.dart';
import 'package:vietlineage_mobile/domain/repositories/account_repository.dart';
import 'package:vietlineage_mobile/presentation/profile/screens/change_password_screen.dart';
import 'package:vietlineage_mobile/presentation/profile/screens/edit_profile_screen.dart';
import 'package:vietlineage_mobile/presentation/profile/screens/phone_verify_screen.dart';
import 'package:vietlineage_mobile/presentation/profile/screens/profile_screen.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_assets.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

import '../api_client_test.dart' show MemoryStore;
import '../auth/register_forgot_screens_test.dart'
    show FakeAccountRepo, FakeAuthRepo;
import '../support/stub_api.dart';

/// ProfileScreen plus the three profile routes, wired like createRouter:
/// each route gets its own ProfileController over the shared AuthController.
Future<AuthController> _pumpProfile(
  WidgetTester tester,
  AccountRepository accounts, {
  FakeAuthRepo? authRepo,
}) async {
  final auth = AuthController(authRepo ?? FakeAuthRepo());
  await auth.restore();
  addTearDown(auth.dispose);
  Widget withProfile(Widget screen) => ChangeNotifierProvider(
        create: (_) => ProfileController(accounts, auth),
        child: screen,
      );
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => const Scaffold(body: ProfileScreen()),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (_, __) => withProfile(const EditProfileScreen()),
      ),
      GoRoute(
        path: AppRoutes.changePassword,
        builder: (_, __) => withProfile(const ChangePasswordScreen()),
      ),
      GoRoute(
        path: AppRoutes.phoneVerify,
        builder: (_, __) => withProfile(const PhoneVerifyScreen()),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: auth,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return auth;
}

Future<void> _tapButton(WidgetTester tester, Type type, String label) async {
  final button = find.widgetWithText(type, label);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

/// From the profile: opens phone verification, sends a code to [sentTo],
/// optionally edits the phone box to [editedTo], then confirms the code.
Future<void> _verifyPhone(
  WidgetTester tester, {
  required String sentTo,
  String? editedTo,
}) async {
  await tester.tap(find.text(AppStrings.verifyPhoneTitle));
  await tester.pumpAndSettle();
  final phoneField = find.widgetWithText(TextFormField, AppStrings.phoneLabel);
  await tester.enterText(phoneField, sentTo);
  await _tapButton(tester, OutlinedButton, AppStrings.sendPhoneOtp);
  if (editedTo != null) {
    await tester.enterText(phoneField, editedTo);
  }
  await tester.enterText(
    find.widgetWithText(TextFormField, AppStrings.otpCodeLabel),
    '123456',
  );
  await _tapButton(tester, FilledButton, AppStrings.confirmPhoneOtp);
}

class _BrokenAvatarAuthRepo extends FakeAuthRepo {
  @override
  Future<Account?> restore() async => const Account(
        id: 1,
        email: 'duy@example.com',
        fullName: 'Bảo Duy',
        emailVerified: true,
        phoneVerified: false,
        avatarUrl: 'https://cdn.example.com/missing.jpg',
      );
}

Matcher _failsWith(String message) =>
    throwsA(isA<AppFailure>().having((e) => e.message, 'message', message));

void main() {
  testWidgets('saving a new name updates the account shown across the app',
      (tester) async {
    final accounts = FakeAccountRepo();
    final auth = await _pumpProfile(tester, accounts);
    expect(find.text('Bảo Duy'), findsOneWidget);

    await tester.tap(find.text(AppStrings.editProfile));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, AppStrings.fullName),
      'Nguyễn Bảo Duy',
    );
    await _tapButton(tester, FilledButton, AppStrings.saveProfile);

    expect(accounts.savedFullName, 'Nguyễn Bảo Duy');
    expect(accounts.savedUpdateAvatar, isFalse);
    expect(auth.account!.fullName, 'Nguyễn Bảo Duy');
    expect(find.byType(EditProfileScreen), findsNothing);
    expect(find.text('Nguyễn Bảo Duy'), findsOneWidget);
    expect(find.text('Bảo Duy'), findsNothing);
  });

  testWidgets('a broken avatar link still shows the person icon',
      (tester) async {
    // Widget tests answer every network image with HTTP 400.
    await _pumpProfile(tester, FakeAccountRepo(),
        authRepo: _BrokenAvatarAuthRepo());
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(CircleAvatar),
        matching: find.byIcon(AppAssets.profileIcon),
      ),
      findsWidgets,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('logout asks first and cancel keeps the session', (tester) async {
    final authRepo = FakeAuthRepo();
    final auth =
        await _pumpProfile(tester, FakeAccountRepo(), authRepo: authRepo);
    final logout = find.byIcon(AppAssets.logoutIcon);
    // The profile list builds lazily, so scroll until the button exists.
    await tester.scrollUntilVisible(logout, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(logout);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.logoutConfirmTitle), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, AppStrings.cancel));
    await tester.pumpAndSettle();
    expect(authRepo.loggedOut, isFalse);
    expect(auth.status, SessionStatus.signedIn);

    await tester.tap(logout);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, AppStrings.logout));
    await tester.pumpAndSettle();
    expect(authRepo.loggedOut, isTrue);
  });

  testWidgets('a wrong current password is explained and keeps the session',
      timeout: const Timeout(Duration(minutes: 1)), (tester) async {
    final requests = <RequestOptions>[];
    final store = MemoryStore();
    // BE AuthServiceImpl.changePassword: UnauthorizedException → 401 with
    // errorCode UNAUTHORIZED.
    final api = await stubApi(
      requests,
      (_) => const StubReply(401, errorCode: 'UNAUTHORIZED'),
      store: store,
    );
    final authRepo = FakeAuthRepo();
    final auth = await _pumpProfile(
      tester,
      RestAccountRepository(api),
      authRepo: authRepo,
    );

    await tester.tap(find.text(AppStrings.changePasswordTitle));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Password1');
    await tester.enterText(fields.at(1), 'NewPassword2');
    await tester.enterText(fields.at(2), 'NewPassword2');
    await _tapButton(tester, FilledButton, AppStrings.changePasswordTitle);

    expect(find.text(AppStrings.currentPasswordIncorrect), findsOneWidget);
    expect(find.text(AppStrings.unauthorized), findsNothing);
    expect(find.byType(ChangePasswordScreen), findsOneWidget);
    expect(requests.map((r) => '${r.method} ${r.path}'),
        ['PUT /users/me/password']);
    expect(auth.status, SessionStatus.signedIn);
    expect(authRepo.loggedOut, isFalse);
    expect(store.pair?.accessToken, 'access');
  });

  test('change password keeps the session message for other 401s', () async {
    // The JWT entry point answers an expired token with 401 and no errorCode.
    final api = await stubApi([], (_) => const StubReply(401));
    await expectLater(
      RestAccountRepository(api).changePassword(
        currentPassword: 'Password1',
        newPassword: 'NewPassword2',
      ),
      _failsWith(AppStrings.unauthorized),
    );
  });

  testWidgets('phone verification shows the number as BE stored it',
      (tester) async {
    final accounts = FakeAccountRepo();
    final auth = await _pumpProfile(tester, accounts);
    expect(find.text(AppStrings.phoneUnverifiedBadge), findsOneWidget);

    await _verifyPhone(tester, sentTo: '0912345678');

    expect(accounts.sentPhones, ['0912345678']);
    expect(accounts.phoneVerifyCalls, 1);
    expect(accounts.fetchAccountCalls, 1);
    expect(find.byType(PhoneVerifyScreen), findsNothing);
    expect(auth.account!.phone, '+84912345678');
    expect(auth.account!.phoneVerified, isTrue);
    expect(find.text('+84912345678'), findsOneWidget);
    expect(find.text(AppStrings.phoneVerifiedBadge), findsOneWidget);
  });

  testWidgets(
      'if the account cannot be read back, the number shown is the one '
      'the code was sent to', (tester) async {
    final accounts = FakeAccountRepo()
      ..fetchAccountError = const AppFailure(AppStrings.unauthorized);
    final auth = await _pumpProfile(tester, accounts);

    // Editing the box after sending does not change what BE verifies: it
    // binds the pending number the code was sent to.
    await _verifyPhone(tester, sentTo: '0912345678', editedTo: '0987654321');

    expect(accounts.fetchAccountCalls, 1);
    expect(find.byType(PhoneVerifyScreen), findsNothing);
    expect(auth.account!.phone, '0912345678');
    expect(auth.account!.phoneVerified, isTrue);
    expect(find.text('0912345678'), findsOneWidget);
    expect(find.text(AppStrings.phoneVerifiedBadge), findsOneWidget);
  });

  test('the account is read back with GET /users/me', () async {
    final requests = <RequestOptions>[];
    final api = await stubApi(
      requests,
      (request) => '${request.method} ${request.path}' == 'GET /users/me'
          ? const StubReply(200, data: {
              'id': 1,
              'email': 'duy@example.com',
              'fullName': 'Bảo Duy',
              'emailVerified': true,
              'phone': '+84912345678',
              'phoneVerified': true,
            })
          : const StubReply(404),
    );

    final account = await RestAccountRepository(api).fetchAccount();

    expect(account.phone, '+84912345678');
    expect(account.phoneVerified, isTrue);
    expect(requests.map((r) => '${r.method} ${r.path}'), ['GET /users/me']);
  });

  group('avatar upload', () {
    final jpeg = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3, 4]);
    const uploadUrl = 'http://127.0.0.1:18080/storage/avatar?signature=abc';
    const publicUrl = 'https://cdn.example.com/avatars/duy.jpg';

    StubReply Function(RequestOptions) backend(Map<String, Object?> ticket) =>
        (request) => switch ('${request.method} ${request.path}') {
              'POST /storage/presigned-upload-url' => StubReply(200, data: {
                  'uploadUrl': uploadUrl,
                  'publicUrl': publicUrl,
                  'expiresAt': DateTime.now()
                      .add(const Duration(minutes: 10))
                      .toUtc()
                      .toIso8601String(),
                  'httpMethod': 'PUT',
                  ...ticket,
                }),
              'PATCH /users/me' => StubReply(200, data: {
                  'id': 1,
                  'email': 'duy@example.com',
                  'fullName': 'Bảo Duy',
                  'emailVerified': true,
                  'phoneVerified': false,
                  'avatarUrl': request.data['avatarUrl'],
                }),
              _ => const StubReply(200),
            };

    test('PUTs the photo to the signed URL without the Bearer token', () async {
      final requests = <RequestOptions>[];
      final api = await stubApi(
        requests,
        backend({
          'requiredHeaders': {'Content-Type': 'image/jpeg'},
        }),
      );
      final repo = RestAccountRepository(api);

      final url = await repo.uploadAvatar(jpeg);
      final saved =
          await repo.updateProfile(updateAvatar: true, avatarUrl: url);

      expect(url, publicUrl);
      expect(saved.avatarUrl, publicUrl);
      final [presign, upload, patch] = requests;
      expect(presign.headers['Authorization'], 'Bearer access');
      expect(presign.data, {
        'targetType': 'USER_AVATAR',
        'fileName': 'anh.jpg',
        'contentType': 'image/jpeg',
        'fileSize': jpeg.length,
      });
      expect(upload.method, 'PUT');
      expect(upload.uri.toString(), uploadUrl);
      expect(
        upload.headers.keys.map((key) => key.toLowerCase()),
        isNot(contains('authorization')),
      );
      expect(upload.headers['content-type'], 'image/jpeg');
      expect(upload.data, jpeg);
      expect(upload.followRedirects, isFalse);
      expect(patch.method, 'PATCH');
      expect(patch.data, {'avatarUrl': publicUrl});
    });

    test('rejects public avatar URL longer than backend limit before upload',
        () async {
      final requests = <RequestOptions>[];
      final api = await stubApi(
          requests,
          backend({
            'publicUrl':
                'https://cdn.example.com/${List.filled(256, 'a').join()}',
          }));
      await expectLater(RestAccountRepository(api).uploadAvatar(jpeg),
          _failsWith(AppStrings.avatarUrlTooLong));
      expect(requests.map((r) => r.method), ['POST']);
    });

    test('expired avatar ticket fails before uploading', () async {
      final requests = <RequestOptions>[];
      final api = await stubApi(
          requests,
          backend({
            'expiresAt': DateTime.now()
                .subtract(const Duration(minutes: 1))
                .toUtc()
                .toIso8601String(),
          }));
      await expectLater(RestAccountRepository(api).uploadAvatar(jpeg),
          _failsWith(AppStrings.storageTicketExpired));
      expect(requests.map((r) => r.method), ['POST']);
    });

    test('unconfigured storage origin is rejected before sending photo',
        () async {
      final requests = <RequestOptions>[];
      final api = await stubApi(
          requests,
          backend({
            'uploadUrl': 'https://untrusted.example.test/path?signature=fake',
          }));
      await expectLater(RestAccountRepository(api).uploadAvatar(jpeg),
          _failsWith(AppStrings.storageOriginBlocked));
      expect(requests.map((r) => r.method), ['POST']);
    });

    test('default storage allowlist accepts R2 and debug MinIO, blocks spoofs',
        () {
      expect(
        ApiConfig.allowsStorageUpload(Uri.parse(
            'https://0123456789abcdef0123456789abcdef.r2.cloudflarestorage.com/vietlineage-media/avatar.jpg?X-Amz-Signature=ok')),
        isTrue,
      );
      expect(
        ApiConfig.allowsStorageUpload(Uri.parse(
            'https://vietlineage-media.0123456789abcdef0123456789abcdef.r2.cloudflarestorage.com/avatar.jpg?X-Amz-Signature=ok')),
        isTrue,
      );
      expect(
        ApiConfig.allowsStorageUpload(
            Uri.parse('http://localhost:19000/vietlineage-media/avatar.jpg')),
        isTrue,
      );
      expect(
        ApiConfig.allowsStorageUpload(Uri.parse(
            'https://0123456789abcdef0123456789abcdef.r2.cloudflarestorage.com.evil.test/avatar.jpg')),
        isFalse,
      );
      expect(
        ApiConfig.allowsStorageUpload(
            Uri.parse('https://untrusted.example.test/avatar.jpg')),
        isFalse,
      );
    });

    test('refuses a ticket that asks for an Authorization header', () async {
      final requests = <RequestOptions>[];
      final api = await stubApi(
        requests,
        backend({
          'requiredHeaders': {
            'Content-Type': 'image/jpeg',
            'Authorization': 'Bearer leaked',
          },
        }),
      );

      await expectLater(
        RestAccountRepository(api).uploadAvatar(jpeg),
        _failsWith(AppStrings.mediaStorageUnavailable),
      );
      expect(requests.map((r) => r.method), ['POST']);
    });
  });
}
