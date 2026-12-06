import 'package:flutter/foundation.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../../domain/models.dart';
import '../../domain/repositories.dart';

enum SessionStatus { loading, signedOut, signedIn, restoreFailed }

class AuthController extends ChangeNotifier {
  AuthController(this.repository);
  final AuthRepository repository;
  SessionStatus _status = SessionStatus.loading;
  Account? _account;
  bool _busy = false;
  bool _disposed = false;
  String? _error;
  String? _logoutWarning;

  SessionStatus get status => _status;
  Account? get account => _account;
  bool get busy => _busy;
  String? get error => _error;
  String? get logoutWarning => _logoutWarning;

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
    _notify();
    try {
      _account = await repository.login(email, password);
      _status = SessionStatus.signedIn;
    } catch (e) {
      _error = displayError(e);
    } finally {
      _busy = false;
      _notify();
    }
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
    super.dispose();
  }
}
