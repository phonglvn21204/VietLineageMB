import 'package:flutter/foundation.dart';
import '../../domain/failure.dart';
import '../../domain/models/event_detail.dart';
import '../../domain/models/event_calendar.dart';
import '../../domain/models/finance_settlement.dart';
import '../../domain/models/page_data.dart';
import '../../domain/models/donation_operation.dart';
import '../../domain/models/donation.dart';
import '../../domain/repositories/donation_repository.dart';
import '../../domain/models/event_finance.dart';
import '../../domain/models/event_options.dart';
import '../../domain/models/finance_management.dart';
import '../../domain/models/private_photo.dart';
import '../../domain/repositories/event_feature_repository.dart';
import '../../domain/repositories/finance_management_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../common/paged_controller.dart';
import '../../domain/repositories/finance_read_repository.dart';
import 'finance_read_controller.dart';

class FinanceManagementController extends ChangeNotifier {
  FinanceManagementController(
      this.clanId, this.eventId, this.events, this.repository,
      {this.donations}) {
    cash = PagedController((page) => repository.cash(plan!.id, page));
    expenses = PagedController((page) => repository.expenses(plan!.id, page));
  }
  final int clanId, eventId;
  final EventFeatureRepository events;
  final FinanceManagementRepository repository;
  final DonationRepository? donations;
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

  FinanceReadController? get reader {
    final source = repository;
    final current = plan;
    if (source is! FinanceReadRepository || current == null) return null;
    return FinanceReadController(
      source as FinanceReadRepository,
      current.id,
      () => active && !busy && owner && plan?.id == current.id,
      ownCash: false,
    );
  }

  Future<FinanceSettlementCheck> settlement() async {
    final current = plan;
    final currentEvent = event;
    final source = donations;
    final reads = reader;
    if (!canWrite ||
        current == null ||
        currentEvent == null ||
        source == null ||
        reads == null ||
        !const {'FUNDRAISING', 'CLOSED'}.contains(current.state)) {
      throw const AppFailure(AppStrings.forbidden);
    }
    void requireCurrent() {
      if (!active ||
          !owner ||
          !source.sessionActive ||
          !identical(plan, current)) {
        throw const AppFailure(AppStrings.sessionExpired);
      }
    }

    Future<List<T>> all<T>(Future<PageData<T>> Function(int page) load,
        int Function(T) key) async {
      final rows = <int, T>{};
      for (var page = 0; page < 100; page++) {
        requireCurrent();
        final result = await load(page);
        requireCurrent();
        for (final row in result.items) {
          rows[key(row)] = row;
        }
        if (result.last) return List.unmodifiable(rows.values);
      }
      throw const AppFailure(AppStrings.invalidResponse);
    }

    final campaigns = (await all(source.campaigns, (item) => item.id))
        .where((item) => item.eventId == eventId)
        .toList();
    final ids = campaigns.map((item) => item.id).toSet();
    final receipts = await all(
        (page) => repository.cash(current.id, page), (item) => item.id);
    final expenses = await all(
        (page) => repository.expenses(current.id, page), (item) => item.id);
    final related = ids.isEmpty
        ? const <Donation>[]
        : (await all(source.ledger, (item) => item.id))
            .where((item) => ids.contains(item.campaignId))
            .toList();
    final refunds = <({int donationId, RefundRequest request})>[];
    for (final donation in related) {
      if (donation.origin != 'MVP_RECORDED' ||
          (donation.confirmedAmount ?? 0) == 0) {
        continue;
      }
      final children = await all(
          (page) => source.refunds(donation.id, page), (item) => item.id);
      for (final child in children) {
        if (const {'REQUESTED', 'APPROVED', 'PARTIALLY_COMPLETED'}
            .contains(child.status)) {
          refunds.add((donationId: donation.id, request: child));
        }
      }
    }
    final report = await reads.repository.report(current.id);
    requireCurrent();
    if (report.state != current.state) {
      throw const AppFailure(AppStrings.conflict);
    }
    final end = EventCalendar.parse(currentEvent.endTime) ??
        EventCalendar.parse(currentEvent.startTime);
    return FinanceSettlementCheck(
        plan: current,
        eventEndReached:
            end != null && !end.isAfter(EventCalendar.vietnamNow()),
        openCampaigns:
            campaigns.where((item) => item.status == 'OPEN').toList(),
        pendingCash: receipts.where((item) => item.state == 'PENDING').toList(),
        pendingExpenses: expenses
            .where((item) =>
                const {'DRAFT', 'SUBMITTED', 'APPROVED'}.contains(item.state))
            .toList(),
        pendingDonations:
            related.where((item) => item.status == 'PENDING').toList(),
        pendingRefunds: List.unmodifiable(refunds),
        bankRefundReserved: report.bank.refundReserved);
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
      int targetId, int version, String purpose, PrivatePhoto photo,
      {bool restart = false}) async {
    if (!canWrite || plan == null) throw const AppFailure(AppStrings.forbidden);
    return repository.proof(plan!.id, targetId, version, purpose, photo,
        restart: restart);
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
