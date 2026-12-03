import 'package:flutter/foundation.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../../domain/models.dart';
import '../../domain/repositories.dart';

enum SessionStatus { loading, signedOut, signedIn, restoreFailed }

class AuthController extends ChangeNotifier {
  AuthController(this.repository);
  final AuthRepository repository;
  SessionStatus status = SessionStatus.loading;
  Account? account;
  bool busy = false;
  bool _disposed = false;
  String? error;
  String? logoutWarning;

  Future<void> restore() async {
    if (_disposed || busy) return;
    busy = true;
    status = SessionStatus.loading;
    error = null;
    _notify();
    try {
      account = await repository.restore();
      status = account == null ? SessionStatus.signedOut : SessionStatus.signedIn;
    } catch (e) {
      error = displayError(e);
      status = SessionStatus.restoreFailed;
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> login(String email, String password) async {
    if (_disposed || busy) return;
    busy = true;
    error = null;
    logoutWarning = null;
    _notify();
    try {
      account = await repository.login(email, password);
      status = SessionStatus.signedIn;
    } catch (e) {
      error = displayError(e);
    } finally {
      busy = false;
      _notify();
    }
  }

  void expired() {
    if (_disposed) return;
    account = null;
    status = SessionStatus.signedOut;
    error = AppStrings.sessionExpiredLogin;
    _notify();
  }

  Future<void> logout() async {
    if (_disposed || busy) return;
    busy = true;
    _notify();
    try {
      await repository.logout();
    } catch (_) {
      logoutWarning = AppStrings.logoutWarning;
    } finally {
      account = null;
      status = SessionStatus.signedOut;
      error = null;
      busy = false;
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
