import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/repositories/auth_flow_repository.dart';
import '../../shared_ui/constants/app_strings.dart';

class RegisterController extends ChangeNotifier {
  RegisterController(this.repository, {this.cooldownDuration = 60});

  final AuthFlowRepository repository;
  final int cooldownDuration;

  bool _busy = false;
  bool _disposed = false;
  String? _error;
  String? _info;
  String _email = '';
  int _resendSeconds = 0;
  Timer? _timer;

  bool get busy => _busy;
  String? get error => _error;
  String? get info => _info;
  String get email => _email;
  int get resendSeconds => _resendSeconds;

  void seedEmail(String value) {
    final trimmed = value.trim().toLowerCase();
    if (trimmed.isNotEmpty) {
      _email = trimmed;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) async {
    if (_disposed || _busy) {
      return false;
    }
    _busy = true;
    _error = null;
    _info = null;
    _notify();
    try {
      final created = await repository.register(
        fullName: fullName,
        email: email,
        password: password,
        phone: phone,
      );
      _email = created.email;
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

  Future<bool> verifyEmail({
    required String email,
    required String otp,
  }) async {
    if (_disposed || _busy) {
      return false;
    }
    _busy = true;
    _error = null;
    _info = null;
    _notify();
    try {
      await repository.verifyEmail(email: email, otp: otp);
      return true;
    } catch (e) {
      _error = displayError(e);
      return false;
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<bool> resendOtp(String email) async {
    if (_disposed || _busy || _resendSeconds > 0) {
      return false;
    }
    _busy = true;
    _error = null;
    _info = null;
    _notify();
    try {
      await repository.resendVerificationOtp(email: email);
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
    _timer?.cancel();
    super.dispose();
  }
}
