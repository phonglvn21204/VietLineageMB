import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vietlineage_mobile/application/account/profile_controller.dart';
import 'package:vietlineage_mobile/application/auth/auth_controller.dart';
import 'package:vietlineage_mobile/application/auth/forgot_password_controller.dart';
import 'package:vietlineage_mobile/application/auth/register_controller.dart';
import 'package:vietlineage_mobile/application/clans/join_clan_controller.dart';
import 'package:vietlineage_mobile/domain/models/account.dart';
import 'package:vietlineage_mobile/domain/models/invitation.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/repositories/account_repository.dart';
import 'package:vietlineage_mobile/domain/repositories/auth_flow_repository.dart';
import 'package:vietlineage_mobile/domain/repositories/auth_repository.dart';
import 'package:vietlineage_mobile/domain/repositories/invitation_repository.dart';
import 'package:vietlineage_mobile/presentation/auth/screens/forgot_password_screen.dart';
import 'package:vietlineage_mobile/presentation/auth/screens/register_screen.dart';
import 'package:vietlineage_mobile/presentation/clans/screens/join_clan_screen.dart';
import 'package:vietlineage_mobile/presentation/profile/screens/change_password_screen.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

class _FakeAuthFlowRepo implements AuthFlowRepository {
  bool forgotSent = false;
  bool otpVerified = false;
  bool passwordReset = false;

  @override
  Future<Account> register({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) async =>
      Account(
        id: 1,
        email: email,
        fullName: fullName,
        emailVerified: false,
        phoneVerified: false,
      );

  @override
  Future<void> verifyEmail(
      {required String email, required String otp}) async {}

  @override
  Future<void> resendVerificationOtp({required String email}) async {}

  @override
  Future<void> forgotPassword({required String email}) async {
    forgotSent = true;
  }

  @override
  Future<ResetOtpSession> verifyResetOtp({
    required String email,
    required String otp,
  }) async {
    otpVerified = true;
    return const ResetOtpSession(resetToken: 'reset-tok', expiresIn: 600);
  }

  @override
  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    passwordReset = true;
  }

  @override
  Future<Account> loginWithGoogle(String idToken) => throw UnimplementedError();

  @override
  Future<Account> linkGoogleAccount({
    required String idToken,
    required String currentPassword,
  }) =>
      throw UnimplementedError();
}

// FakeAuthRepo, FakeAccountRepo and FakeInvitationRepo are shared with
// test/account and test/clans. Every call succeeds unless a test sets an error.
class FakeAuthRepo implements AuthRepository {
  bool loggedOut = false;

  @override
  Future<Account?> restore() async => const Account(
        id: 1,
        email: 'duy@example.com',
        fullName: 'Bảo Duy',
        emailVerified: true,
        phoneVerified: false,
      );

  @override
  Future<Account> login(String email, String password) async =>
      (await restore())!;

  @override
  Future<void> logout() async {
    loggedOut = true;
  }
}

class FakeAccountRepo implements AccountRepository {
  bool changedPassword = false;
  Object? changePasswordError;
  String? savedFullName;
  bool? savedUpdateAvatar;
  String? savedAvatarUrl;
  final sentPhones = <String>[];
  int phoneVerifyCalls = 0;
  Object? fetchAccountError;
  int fetchAccountCalls = 0;

  /// GET /users/me: BE keeps a verified number as +84...
  @override
  Future<Account> fetchAccount() async {
    fetchAccountCalls++;
    final error = fetchAccountError;
    if (error != null) {
      throw error;
    }
    return Account(
      id: 1,
      email: 'duy@example.com',
      fullName: 'Bảo Duy',
      emailVerified: true,
      phone: phoneVerifyCalls > 0 ? '+84912345678' : null,
      phoneVerified: phoneVerifyCalls > 0,
    );
  }

  @override
  Future<Account> updateProfile({
    String? fullName,
    bool updateAvatar = false,
    String? avatarUrl,
  }) async {
    savedFullName = fullName;
    savedUpdateAvatar = updateAvatar;
    savedAvatarUrl = avatarUrl;
    return Account(
      id: 1,
      email: 'duy@example.com',
      fullName: fullName ?? 'Bảo Duy',
      emailVerified: true,
      phoneVerified: false,
      avatarUrl: avatarUrl,
    );
  }

  @override
  Future<String> uploadAvatar(Uint8List bytes) async =>
      'https://cdn.example.com/avatar.jpg';

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final error = changePasswordError;
    if (error != null) {
      throw error;
    }
    changedPassword = true;
  }

  @override
  Future<void> sendPhoneOtp(String phone) async {
    sentPhones.add(phone);
  }

  @override
  Future<void> verifyPhoneOtp(String code) async {
    phoneVerifyCalls++;
  }
}

class FakeInvitationRepo implements InvitationRepository {
  static const pendingInvite = ClanInvitation(
    id: 1,
    clanId: 3,
    inviteeEmail: 'duy@example.com',
    inviteCode: 'INVITE123456',
    status: 'PENDING',
  );

  Object? listError;
  final accepted = <String>[];
  final declined = <String>[];

  @override
  Future<PageData<ClanInvitation>> myInvitations(int page) async {
    final error = listError;
    if (error != null) {
      throw error;
    }
    final code = pendingInvite.inviteCode;
    final answered = accepted.contains(code) || declined.contains(code);
    return PageData([if (!answered) pendingInvite], last: true);
  }

  @override
  Future<ClanInvitation> lookupByCode(String code) async => ClanInvitation(
        id: 2,
        clanId: 4,
        inviteeEmail: 'duy@example.com',
        inviteCode: code.trim().toUpperCase(),
        status: 'PENDING',
      );

  @override
  Future<ClanInvitation> accept(String code) async {
    accepted.add(code);
    final pending = code == pendingInvite.inviteCode;
    return ClanInvitation(
      id: pending ? 1 : 2,
      clanId: pending ? pendingInvite.clanId : 4,
      inviteeEmail: 'duy@example.com',
      inviteCode: code,
      status: 'ACCEPTED',
    );
  }

  @override
  Future<ClanInvitation> decline(String code) async {
    declined.add(code);
    return ClanInvitation(
      id: 1,
      clanId: 3,
      inviteeEmail: 'duy@example.com',
      inviteCode: code,
      status: 'DECLINED',
    );
  }
}

void main() {
  for (final width in [320.0, 393.0]) {
    for (final scale in [1.0, 2.5]) {
      testWidgets(
          'register screen validates cleanly at $width dp, scale $scale',
          (tester) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final controller =
            RegisterController(_FakeAuthFlowRepo(), cooldownDuration: 0);
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: controller,
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(scale),
                ),
                child: child!,
              ),
              home: const RegisterScreen(),
            ),
          ),
        );
        final submit =
            find.widgetWithText(FilledButton, AppStrings.registerAction);
        await tester.ensureVisible(submit);
        await tester.pumpAndSettle();
        await tester.tap(submit);
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.requiredFullName), findsOneWidget);
        expect(find.text(AppStrings.invalidEmail), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('forgot password walks through all 3 steps cleanly',
      (tester) async {
    final repo = _FakeAuthFlowRepo();
    final controller = ForgotPasswordController(repo, cooldownDuration: 0);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: const MaterialApp(home: ForgotPasswordScreen()),
      ),
    );

    await tester.enterText(find.byType(TextFormField), 'duy@example.com');
    await tester
        .tap(find.widgetWithText(FilledButton, AppStrings.sendResetOtp));
    await tester.pumpAndSettle();
    expect(repo.forgotSent, isTrue);
    expect(controller.step, ForgotPasswordStep.otp);

    await tester.enterText(find.byType(TextFormField), '123456');
    await tester
        .tap(find.widgetWithText(FilledButton, AppStrings.verifyResetOtp));
    await tester.pumpAndSettle();
    expect(repo.otpVerified, isTrue);
    expect(controller.step, ForgotPasswordStep.newPassword);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'NewPass123');
    await tester.enterText(fields.at(1), 'NewPass123');
    await tester
        .tap(find.widgetWithText(FilledButton, AppStrings.resetPasswordAction));
    await tester.pumpAndSettle();
    expect(repo.passwordReset, isTrue);
  });

  testWidgets('change password clears session and blocks same password',
      (tester) async {
    final authRepo = FakeAuthRepo();
    final accountRepo = FakeAccountRepo();
    final auth = AuthController(authRepo);
    await auth.restore();
    final profile = ProfileController(accountRepo, auth);
    addTearDown(profile.dispose);
    addTearDown(auth.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: profile,
        child: const MaterialApp(home: ChangePasswordScreen()),
      ),
    );
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Password1');
    await tester.enterText(fields.at(1), 'Password1');
    await tester.enterText(fields.at(2), 'Password1');
    final button =
        find.widgetWithText(FilledButton, AppStrings.changePasswordTitle);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.passwordSameAsCurrent), findsOneWidget);
    expect(accountRepo.changedPassword, isFalse);

    await tester.enterText(fields.at(1), 'NewPassword2');
    await tester.enterText(fields.at(2), 'NewPassword2');
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(accountRepo.changedPassword, isTrue);
    expect(authRepo.loggedOut, isTrue);
    expect(auth.status, SessionStatus.signedOut);
  });

  testWidgets('join clan screen lists pending invites and validates lookup',
      (tester) async {
    final controller = JoinClanController(FakeInvitationRepo());
    await controller.loadInvitations();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: const MaterialApp(home: JoinClanScreen()),
      ),
    );
    expect(find.text(AppStrings.inviteCodeDisplay('INVITE123456')),
        findsOneWidget);
    final lookup = find.widgetWithText(FilledButton, AppStrings.lookupInvite);
    await tester.ensureVisible(lookup);
    await tester.tap(lookup);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.invalidInviteCode), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
