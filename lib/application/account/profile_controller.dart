import 'package:flutter/foundation.dart';

import '../../domain/models/account.dart';
import '../../domain/repositories/account_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../auth/auth_controller.dart';

class ProfileController extends ChangeNotifier {
  ProfileController(this.repository, this.auth);

  final AccountRepository repository;
  final AuthController auth;

  bool _busy = false;
  bool _uploadingAvatar = false;
  bool _disposed = false;
  String? _error;
  String? _message;
  bool _phoneOtpSent = false;
  String? _otpPhone;

  bool get busy => _busy;
  bool get uploadingAvatar => _uploadingAvatar;
  String? get error => _error;
  String? get message => _message;
  bool get phoneOtpSent => _phoneOtpSent;
  Account? get account => auth.account;

  Future<bool> saveProfile({
    required String fullName,
    bool updateAvatar = false,
    String? avatarUrl,
  }) async {
    if (_disposed || _busy) {
      return false;
    }
    _busy = true;
    _error = null;
    _message = null;
    _notify();
    try {
      final updated = await repository.updateProfile(
        fullName: fullName,
        updateAvatar: updateAvatar,
        avatarUrl: avatarUrl,
      );
      auth.updateAccount(updated);
      _message = AppStrings.profileUpdated;
      return true;
    } catch (e) {
      _error = displayError(e);
      return false;
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<String?> uploadAvatar(Uint8List bytes) async {
    if (_disposed || _uploadingAvatar || _busy) {
      return null;
    }
    _uploadingAvatar = true;
    _error = null;
    _notify();
    try {
      return await repository.uploadAvatar(bytes);
    } catch (e) {
      _error = displayError(e);
      return null;
    } finally {
      _uploadingAvatar = false;
      _notify();
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_disposed || _busy) {
      return false;
    }
    _busy = true;
    _error = null;
    _message = null;
    _notify();
    try {
      await repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      await auth.completePasswordChanged();
      return true;
    } catch (e) {
      _error = displayError(e);
      return false;
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<bool> sendPhoneOtp(String phone) async {
    if (_disposed || _busy) {
      return false;
    }
    _busy = true;
    _error = null;
    _message = null;
    _notify();
    try {
      await repository.sendPhoneOtp(phone);
      _otpPhone = phone.trim();
      _phoneOtpSent = true;
      _message = AppStrings.phoneOtpSent;
      return true;
    } catch (e) {
      _error = displayError(e);
      return false;
    } finally {
      _busy = false;
      _notify();
    }
  }

  /// BE answers the check without the account and stores the number in its
  /// own format (+84...), so the account is read back. If that read fails,
  /// the number the code was sent to is shown: BE binds that one, even if the
  /// phone box was edited after sending.
  Future<bool> verifyPhoneOtp(String code) async {
    final phone = _otpPhone;
    if (_disposed || _busy || phone == null) {
      return false;
    }
    _busy = true;
    _error = null;
    _message = null;
    _notify();
    try {
      await repository.verifyPhoneOtp(code);
      final updated = await _readAccountBack() ??
          auth.account?.copyWith(phone: phone, phoneVerified: true);
      if (updated != null) {
        auth.updateAccount(updated);
      }
      _message = AppStrings.phoneVerifiedSuccess;
      return true;
    } catch (e) {
      _error = displayError(e);
      return false;
    } finally {
      _busy = false;
      _notify();
    }
  }

  /// The phone is verified by the time this runs, so a failed read must not
  /// turn that success into an error.
  Future<Account?> _readAccountBack() async {
    try {
      return await repository.fetchAccount();
    } catch (_) {
      return null;
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
