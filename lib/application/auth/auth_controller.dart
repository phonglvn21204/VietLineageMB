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
  String? error;
  String? logoutWarning;

  Future<void> restore() async {
    if (busy) return;
    busy = true;
    status = SessionStatus.loading;
    error = null;
    notifyListeners();
    try {
      account = await repository.restore();
      status = account == null ? SessionStatus.signedOut : SessionStatus.signedIn;
    } catch (e) {
      error = displayError(e);
      status = SessionStatus.restoreFailed;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> login(String email, String password) async {
    if (busy) return;
    busy = true;
    error = null;
    logoutWarning = null;
    notifyListeners();
    try {
      account = await repository.login(email, password);
      status = SessionStatus.signedIn;
    } catch (e) {
      error = displayError(e);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void expired() {
    account = null;
    status = SessionStatus.signedOut;
    error = AppStrings.sessionExpiredLogin;
    notifyListeners();
  }

  Future<void> logout() async {
    if (busy) return;
    busy = true;
    notifyListeners();
    try {
      await repository.logout();
    } catch (_) {
      logoutWarning = AppStrings.logoutWarning;
    } finally {
      account = null;
      status = SessionStatus.signedOut;
      error = null;
      busy = false;
      notifyListeners();
    }
  }
}
