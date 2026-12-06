import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/repositories/auth_flow_repository.dart';
import '../../shared_ui/constants/app_strings.dart';

enum ForgotPasswordStep { email, otp, newPassword }

class ForgotPasswordController extends ChangeNotifier {
  ForgotPasswordController(this.repository, {this.cooldownDuration = 60});

  final AuthFlowRepository repository;
  final int cooldownDuration;

  ForgotPasswordStep _step = ForgotPasswordStep.email;
  bool _busy = false;
  bool _disposed = false;
  String? _error;
  String? _info;
  String _email = '';
  String? _resetToken;
  int _resendSeconds = 0;
  Timer? _timer;

  ForgotPasswordStep get step => _step;
  bool get busy => _busy;
  String? get error => _error;
  String? get info => _info;
  String get email => _email;
  int get resendSeconds => _resendSeconds;

  Future<bool> sendResetOtp(String email) async {
    if (_disposed || _busy) {
      return false;
    }
    final normalized = email.trim().toLowerCase();
    _busy = true;
    _error = null;
    _info = null;
    _notify();
    try {
      await repository.forgotPassword(email: normalized);
      _email = normalized;
      _info = AppStrings.otpRequestAccepted;
      _step = ForgotPasswordStep.otp;
      _startCooldown();
      return true;
    } catch (e) {
      _error = displayError(e);
      return false;
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<bool> resendOtp() async {
    if (_disposed || _busy || _resendSeconds > 0 || _email.isEmpty) {
      return false;
    }
    _busy = true;
    _error = null;
    _info = null;
    _notify();
    try {
      await repository.forgotPassword(email: _email);
      _info = AppStrings.otpRequestAccepted;
      _startCooldown();
      return true;
    } catch (e) {
      _error = displayError(e);
      return false;
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<bool> verifyOtp(String otp) async {
    if (_disposed || _busy || _email.isEmpty) {
      return false;
    }
    _busy = true;
    _error = null;
    _info = null;
    _notify();
    try {
      final session =
          await repository.verifyResetOtp(email: _email, otp: otp.trim());
      _resetToken = session.resetToken;
      _step = ForgotPasswordStep.newPassword;
      return true;
    } catch (e) {
      _error = displayError(e);
      return false;
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<bool> resetPassword(String newPassword) async {
    final token = _resetToken;
    if (_disposed || _busy || token == null || token.isEmpty) {
      return false;
    }
    _busy = true;
    _error = null;
    _info = null;
    _notify();
    try {
      await repository.resetPassword(
          resetToken: token, newPassword: newPassword);
      _resetToken = null;
      return true;
    } catch (e) {
      _error = displayError(e);
      return false;
    } finally {
      _busy = false;
      _notify();
    }
  }

  void backToEmail() {
    if (_disposed || _busy) {
      return;
    }
    _resetToken = null;
    _error = null;
    _info = null;
    _step = ForgotPasswordStep.email;
    _notify();
  }

  void _startCooldown() {
    _timer?.cancel();
    if (cooldownDuration <= 0) {
      _resendSeconds = 0;
      return;
    }
    _resendSeconds = cooldownDuration;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_disposed) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        _resendSeconds = 0;
        timer.cancel();
      } else {
        _resendSeconds -= 1;
      }
      _notify();
    });
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _resetToken = null;
    _timer?.cancel();
    super.dispose();
  }
}
