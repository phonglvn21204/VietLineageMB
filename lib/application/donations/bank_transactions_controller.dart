import 'package:flutter/foundation.dart';
import '../../domain/models/bank_transaction.dart';
import '../../domain/models/donation.dart';
import '../../domain/failure.dart';
import '../../domain/repositories/donation_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../common/paged_controller.dart';

class BankTransactionsController extends ChangeNotifier {
  BankTransactionsController(this.repository)
      : pages = PagedController(repository.bankTransactions);
  final DonationRepository repository;
  final PagedController<BankTransaction> pages;
  bool owner = false, busy = false, _disposed = false, blocked = false;
  String? error;
  bool get active => !_disposed && repository.sessionActive;

  void _notify() {
    if (active) notifyListeners();
  }

  Future<void> open() async {
    if (!active || busy) return;
    busy = true;
    owner = false;
    error = null;
    _notify();
    try {
      final allowed = await repository.isOwner();
      if (!active) return;
      owner = allowed;
      if (owner) {
        await pages.refresh();
        blocked = pages.error != null;
      }
    } catch (cause) {
      if (active) error = displayError(cause);
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<List<Donation>> candidates(BankTransaction transaction) async {
    if (!active || !owner || busy || blocked || !transaction.canMatch)
      {
        return [];
      }
    final found = <int, Donation>{};
    for (var page = 0; page < 100; page++) {
      final result = await repository.ledger(page);
      if (!active) throw const AppFailure(AppStrings.sessionChanged);
      for (final item in result.items) {
        if (item.pending && item.declaredAmount == transaction.amount) {
          found[item.id] = item;
        }
      }
      if (result.last) return List.unmodifiable(found.values);
    }
    throw const AppFailure(AppStrings.donationOverviewLimit);
  }

  Future<void> review(BankTransaction item, String reason,
      {int? donationId}) async {
    if (!active || !owner || busy || blocked || !item.canReview) return;
    busy = true;
    error = null;
    _notify();
    try {
      await repository.reviewBank(item, reason, donationId: donationId);
      if (active) {
        await pages.refresh();
        blocked = pages.error != null;
      }
    } catch (cause) {
      if (active) {
        error = displayError(cause);
        blocked = true;
      }
    } finally {
      busy = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    pages.dispose();
    super.dispose();
  }
}
