import 'dart:typed_data';

import '../models/account.dart';

abstract interface class AccountRepository {
  /// Reads the signed-in account again, as BE stores it.
  Future<Account> fetchAccount();

  Future<Account> updateProfile({
    String? fullName,
    bool updateAvatar = false,
    String? avatarUrl,
  });

  Future<String> uploadAvatar(Uint8List bytes);

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  Future<void> sendPhoneOtp(String phone);

  Future<void> verifyPhoneOtp(String code);
}
