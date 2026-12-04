import 'package:flutter/foundation.dart';
import '../../domain/models/bank_hub.dart';
import '../../domain/repositories/bank_hub_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../common/paged_controller.dart';

class BankHubController extends ChangeNotifier {
  BankHubController(this.repository)
      : accounts = PagedController(repository.accounts);
  final BankHubRepository repository;
  final PagedController<BankHubAccount> accounts;
  BankHubStatus? status;
  BankHostedLink? hosted;
  String? error;
  bool busy = false;
  bool _disposed = false;
  bool get active => !_disposed && repository.sessionActive;
  bool get canContinue =>
      active &&
      hosted != null &&
      DateTime.now().isBefore(hosted!.expiresAt) &&
      status?.state == 'PENDING';
  bool get canChange =>
      active &&
      !busy &&
      status?.enabled == true &&
      status?.state != 'PENDING' &&
      error == null;

  Future<void> _reload() async {
    final value = await repository.status();
    if (!active) return;
    status = value;
    if (value.state != 'PENDING' ||
        (hosted != null && !DateTime.now().isBefore(hosted!.expiresAt))) {
      hosted = null;
    }
    await accounts.refresh();
  }

  Future<void> _run(Future<void> Function() action,
      {bool reloadOnError = false}) async {
    if (busy || !active) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
    } catch (e) {
      if (active) {
        error = displayError(e);
        if (reloadOnError) {
          try {
            await _reload();
          } catch (_) {
            status = null;
            hosted = null;
          }
        } else {
          status = null;
          hosted = null;
        }
      }
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> open() => _run(_reload);

  Future<void> link(BankLinkPurpose purpose, {int? accountId}) async {
    if (!canChange) return;
    final current = status!;
    await _run(() async {
      final value =
          await repository.link(current, purpose, accountId: accountId);
      if (!active) return;
      hosted = value;
      await _reload();
    }, reloadOnError: true);
  }

  Future<void> refresh(BankHubAccount account) async {
    if (!canChange) return;
    await _run(() async {
      await repository.refresh(account);
      await _reload();
    }, reloadOnError: true);
  }

  @override
  void dispose() {
    _disposed = true;
    hosted = null;
    accounts.dispose();
    super.dispose();
  }
}
