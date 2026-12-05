import 'package:flutter/foundation.dart';
import '../../domain/failure.dart';
import '../../domain/models/event_finance.dart';
import '../../domain/repositories/event_finance_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../common/paged_controller.dart';
import '../../domain/repositories/finance_read_repository.dart';
import 'finance_read_controller.dart';

class EventFinanceController extends ChangeNotifier {
  EventFinanceController(this.repository) {
    cash = PagedController((page) => repository.myCash(plan!.id, page));
    expenses = PagedController((page) => repository.expenses(plan!.id, page));
  }
  final EventFinanceRepository repository;
  late final PagedController<FinanceCashReceipt> cash;
  late final PagedController<FinanceExpense> expenses;
  FinancePlan? plan;
  FinanceReport? report;
  bool busy = false;
  bool planUnavailable = false;
  bool _disposed = false;
  String? error;
  bool get active => !_disposed && repository.sessionActive;

  FinanceReadController? get reader {
    final source = repository;
    final current = plan;
    if (source is! FinanceReadRepository || current == null) return null;
    return FinanceReadController(
      source as FinanceReadRepository,
      current.id,
      () => active && !busy && plan?.id == current.id,
      ownCash: true,
    );
  }

  Future<void> open() async {
    if (busy || !active) return;
    busy = true;
    error = null;
    planUnavailable = false;
    notifyListeners();
    try {
      final next = await repository.plan();
      final totals = await repository.report(next.id);
      if (!active) return;
      plan = next;
      report = totals;
      await Future.wait([cash.refresh(), expenses.refresh()]);
    } on FinancePlanUnavailable {
      if (active) {
        plan = null;
        report = null;
        planUnavailable = true;
      }
    } catch (e) {
      if (active) {
        plan = null;
        report = null;
        error = displayError(e);
      }
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    cash.dispose();
    expenses.dispose();
    super.dispose();
  }
}
