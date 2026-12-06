import '../models/account.dart';
import '../models/invitation.dart';

abstract interface class AuthFlowRepository {
  Future<Account> register({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  });

  Future<void> verifyEmail({required String email, required String otp});

  Future<void> resendVerificationOtp({required String email});

  Future<void> forgotPassword({required String email});

  Future<ResetOtpSession> verifyResetOtp({
    required String email,
    required String otp,
  });

  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  });

  Future<Account> loginWithGoogle(String idToken);

  Future<Account> linkGoogleAccount({
    required String idToken,
    required String currentPassword,
  });
}
