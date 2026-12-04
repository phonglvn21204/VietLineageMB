import 'package:flutter/foundation.dart';
import '../../domain/models/donation.dart';
import '../../domain/models/donation_operation.dart';
import '../../domain/repositories/donation_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../common/paged_controller.dart';

class DonationOperationsController extends ChangeNotifier {
  DonationOperationsController(this.repository, this.id)
      : refunds = PagedController((page) => repository.refunds(id, page));
  final DonationRepository repository;
  final int id;
  final PagedController<RefundRequest> refunds;
  Donation? donation;
  bool owner = false, busy = false, _disposed = false;
  String? error, ownerError;
  ({Donation donation, DonationOperationInput input})? _intent;
  bool get uncertain => _intent != null;
  bool get active => !_disposed && repository.sessionActive;
  bool get donor => donation?.donorId == repository.userId;

  void _notify() {
    if (active) notifyListeners();
  }

  Future<void> _read() async {
    final current = await repository.detail(id);
    if (!active) return;
    donation = current;
    owner = false;
    ownerError = null;
    try {
      final allowed = await repository.isOwner();
      if (active) owner = allowed;
    } catch (cause) {
      if (active) ownerError = displayError(cause);
    }
    if (active) await refunds.refresh();
  }

  Future<void> open() async {
    if (!active || busy || uncertain) return;
    busy = true;
    error = null;
    donation = null;
    owner = false;
    _notify();
    try {
      await _read();
    } catch (cause) {
      if (active) error = displayError(cause);
    } finally {
      busy = false;
      _notify();
    }
  }

  bool allows(DonationOperation action, [RefundRequest? child]) =>
      active &&
      !busy &&
      !uncertain &&
      donation != null &&
      error == null &&
      action.allows(donation!, child, donor: donor, owner: owner);

  Future<void> send(DonationOperationInput input) async {
    if (!allows(input.action, input.child) || !input.valid(donation!)) return;
    _intent = (donation: donation!, input: input);
    await retry();
  }

  Future<void> retry() async {
    final intent = _intent;
    if (!active || busy || intent == null) return;
    busy = true;
    error = null;
    _notify();
    try {
      await repository.financialOperation(intent.donation, intent.input);
      if (!active) return;
      _intent = null;
      await _read();
    } on DonationWriteFailure catch (cause) {
      if (!active) return;
      if (cause.problem == DonationWriteProblem.unresolved) {
        error = AppStrings.donationUncertain;
      } else {
        _intent = null;
        error = cause.problem == DonationWriteProblem.staleVersion
            ? AppStrings.donationReviewVersion
            : cause.message ?? AppStrings.rejected;
        try {
          await _read();
        } catch (_) {
          donation = null;
          owner = false;
        }
      }
    } catch (cause) {
      if (active) error = displayError(cause);
    } finally {
      busy = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    refunds.dispose();
    _intent = null;
    super.dispose();
  }
}
