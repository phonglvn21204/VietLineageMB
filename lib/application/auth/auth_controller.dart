import 'package:flutter/foundation.dart';
import '../../domain/failure.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../../domain/models.dart';
import '../../domain/repositories.dart';
import '../../domain/repositories/auth_flow_repository.dart';
import '../../domain/repositories/google_identity_provider.dart';

enum SessionStatus { loading, signedOut, signedIn, restoreFailed }

class AuthController extends ChangeNotifier {
  AuthController(this.repository, {this.googleProvider, this.authFlow});
  final AuthRepository repository;
  final GoogleIdentityProvider? googleProvider;
  final AuthFlowRepository? authFlow;
  String? _pendingGoogleToken;
  bool get googleAvailable =>
      googleProvider?.available == true && authFlow != null;
  bool get googleLinkPending => _pendingGoogleToken != null;
  SessionStatus _status = SessionStatus.loading;
  Account? _account;
  bool _busy = false;
  bool _disposed = false;
  String? _error;
  String? _logoutWarning;
  bool _loginNeedsVerification = false;

  SessionStatus get status => _status;
  Account? get account => _account;
  bool get busy => _busy;
  String? get error => _error;
  String? get logoutWarning => _logoutWarning;
  bool get loginNeedsVerification => _loginNeedsVerification;

  Future<void> restore() async {
    if (_disposed || _busy) return;
    _busy = true;
    _status = SessionStatus.loading;
    _error = null;
    _notify();
    try {
      _account = await repository.restore();
      _status =
          _account == null ? SessionStatus.signedOut : SessionStatus.signedIn;
    } catch (e) {
      _error = displayError(e);
      _status = SessionStatus.restoreFailed;
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<void> login(String email, String password) async {
    if (_disposed || _busy) return;
    _busy = true;
    _error = null;
    _logoutWarning = null;
    _pendingGoogleToken = null;
    _loginNeedsVerification = false;
    _notify();
    try {
      _account = await repository.login(email, password);
      _status = SessionStatus.signedIn;
    } on EmailVerificationRequiredFailure catch (e) {
      _loginNeedsVerification = true;
      _error = e.message;
    } catch (e) {
      _error = displayError(e);
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<void> loginGoogle() async {
    if (_disposed || _busy || !googleAvailable) return;
    _busy = true;
    _error = null;
    _pendingGoogleToken = null;
    _logoutWarning = null;
    _loginNeedsVerification = false;
    _notify();
    try {
      final token = await googleProvider!.requestIdToken();
      if (token == null || _disposed) return;
      try {
        final account = await authFlow!.loginWithGoogle(token);
        if (!_disposed) applySignedIn(account);
      } on GoogleAccountLinkRequired {
        _pendingGoogleToken = token;
        _error = AppStrings.googleLinkRequired;
      }
    } catch (e) {
      _error = displayError(e);
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<void> linkGoogle(String password) async {
    final token = _pendingGoogleToken;
    if (_disposed || _busy || token == null || password.isEmpty) return;
    _busy = true;
    _error = null;
    _notify();
    try {
      final account = await authFlow!
          .linkGoogleAccount(idToken: token, currentPassword: password);
      _pendingGoogleToken = null;
      if (!_disposed) applySignedIn(account);
    } catch (e) {
      _pendingGoogleToken = null;
      _error = displayError(e);
    } finally {
      _busy = false;
      _notify();
    }
  }

  void cancelGoogleLink() {
    if (_busy) return;
    _pendingGoogleToken = null;
    _error = null;
    _notify();
  }

  void updateAccount(Account account) {
    if (_disposed || _status != SessionStatus.signedIn) {
      return;
    }
    _account = account;
    _notify();
  }

  void applySignedIn(Account account) {
    if (_disposed) {
      return;
    }
    _account = account;
    _status = SessionStatus.signedIn;
    _error = null;
    _logoutWarning = null;
    _loginNeedsVerification = false;
    _notify();
  }

  Future<void> completePasswordChanged() async {
    if (_disposed) {
      return;
    }
    try {
      await repository.logout();
    } catch (_) {
      // Server already invalidated every session on password change.
    } finally {
      _account = null;
      _status = SessionStatus.signedOut;
      _error = null;
      _logoutWarning = null;
      _notify();
    }
  }

  void expired() {
    if (_disposed) return;
    _account = null;
    _status = SessionStatus.signedOut;
    _error = AppStrings.sessionExpiredLogin;
    _notify();
  }

  Future<void> logout() async {
    if (_disposed || _busy) return;
    _busy = true;
    _notify();
    try {
      await repository.logout();
    } catch (_) {
      _logoutWarning = AppStrings.logoutWarning;
    } finally {
      _account = null;
      _status = SessionStatus.signedOut;
      _error = null;
      _busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _pendingGoogleToken = null;
    super.dispose();
  }
}
