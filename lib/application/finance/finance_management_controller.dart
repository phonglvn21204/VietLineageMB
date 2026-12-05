import 'package:flutter/foundation.dart';
import '../../domain/failure.dart';
import '../../domain/models/event_detail.dart';
import '../../domain/models/event_finance.dart';
import '../../domain/models/event_options.dart';
import '../../domain/models/finance_management.dart';
import '../../domain/models/private_photo.dart';
import '../../domain/repositories/event_feature_repository.dart';
import '../../domain/repositories/finance_management_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../common/paged_controller.dart';

class FinanceManagementController extends ChangeNotifier {
  FinanceManagementController(
      this.clanId, this.eventId, this.events, this.repository) {
    cash = PagedController((page) => repository.cash(plan!.id, page));
    expenses = PagedController((page) => repository.expenses(plan!.id, page));
  }
  final int clanId, eventId;
  final EventFeatureRepository events;
  final FinanceManagementRepository repository;
  late final PagedController<FinanceCashReceipt> cash;
  late final PagedController<FinanceExpense> expenses;
  FinancePlan? plan;
  EventDetail? event;
  List<EventOption> accounts = const [];
  bool owner = false, busy = false, _disposed = false, missing = false;
  String? error;
  FinanceCommand? _pending;
  bool get uncertain => _pending != null;
  bool get active => !_disposed && repository.sessionActive;
  bool get canWrite =>
      active &&
      owner &&
      !busy &&
      !uncertain &&
      error == null &&
      event != null &&
      (plan?.state != 'SETTLED');
  void _notify() {
    if (active) notifyListeners();
  }

  Future<void> _read() async {
    owner = false;
    missing = false;
    plan = null;
    accounts = const [];
    event = await events.detail(clanId, eventId);
    if (!active) return;
    owner = await events.isOwner(clanId);
    if (!active || !owner) return;
    try {
      plan = await repository.plan();
    } on FinancePlanUnavailable {
      missing = true;
    }
    if (!active) return;
    final found = <int, EventOption>{};
    for (var page = 0; page < 100; page++) {
      final batch = await events.responsible(clanId, page);
      if (!active) return;
      for (final item in batch.items) {
        found[item.id] = item;
      }
      if (batch.last) break;
      if (page == 99) throw const AppFailure(AppStrings.invalidResponse);
    }
    accounts = List.unmodifiable(found.values);
    if (plan != null) await Future.wait([cash.refresh(), expenses.refresh()]);
  }

  Future<void> open() async {
    if (!active || busy || uncertain) return;
    busy = true;
    error = null;
    _notify();
    try {
      await _read();
    } catch (cause) {
      if (active) {
        error = displayError(cause);
        owner = false;
      }
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> submit(FinanceCommand command) async {
    if (!canWrite) return;
    _pending = command;
    await retry();
  }

  Future<void> retry() async {
    final command = _pending;
    if (!active || busy || command == null) return;
    busy = true;
    error = null;
    _notify();
    try {
      await repository.execute(command);
      _pending = null;
      await _read();
    } on FinanceCommandRejected catch (cause) {
      _pending = null;
      if (active) {
        try {
          await _read();
        } catch (_) {
          owner = false;
          plan = null;
        }
        error = displayError(cause);
      }
    } catch (cause) {
      if (active) {
        error = displayError(cause);
        if (_pending == null) {
          owner = false;
          plan = null;
        }
      }
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<int> upload(
      int targetId, int version, String purpose, PrivatePhoto photo) async {
    if (!canWrite || plan == null) throw const AppFailure(AppStrings.forbidden);
    return repository.proof(plan!.id, targetId, version, purpose, photo);
  }

  @override
  void dispose() {
    _disposed = true;
    cash.dispose();
    expenses.dispose();
    _pending = null;
    super.dispose();
  }
}
