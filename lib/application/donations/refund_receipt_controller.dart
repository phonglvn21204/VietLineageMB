import 'package:flutter/foundation.dart';
import '../../domain/models/refund_receipt.dart';
import '../../domain/repositories/donation_repository.dart';
import '../../domain/repositories/refund_receipt_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../../domain/failure.dart';

class RefundReceiptController extends ChangeNotifier {
  RefundReceiptController(this.repository, this.receipts, this.donationId,
      this.requestId, this.transferId);

  final DonationRepository repository;
  final RefundReceiptRepository receipts;
  final int donationId, requestId, transferId;
  RefundReceipt? value;
  bool busy = false, _disposed = false;
  String? error;
  ({
    RefundReceipt current,
    RefundReceiptState state,
    String? reason,
    int? proofId
  })? _pending;
  bool get active => !_disposed && repository.sessionActive;
  bool get uncertain => _pending != null;

  void _notify() {
    if (active) notifyListeners();
  }

  Future<void> load() async {
    if (!active || busy) return;
    busy = true;
    error = null;
    _notify();
    try {
      final result =
          await receipts.refundReceipt(donationId, requestId, transferId);
      if (!active) return;
      value = result;
      if (_pending != null && result.version != _pending!.current.version) {
        // The authoritative resource advanced; never replay a stale action blindly.
        _pending = null;
      }
    } catch (cause) {
      if (active) {
        value = null;
        error = cause is AppFailure ? cause.message : AppStrings.unknownError;
      }
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> send(RefundReceiptState state, String? reason,
      {int? proofId}) async {
    final current = value;
    if (!active ||
        busy ||
        uncertain ||
        current == null ||
        !current.allowed.contains(state)) {
      return;
    }
    _pending =
        (current: current, state: state, reason: reason, proofId: proofId);
    await retry();
  }

  Future<void> retry() async {
    final pending = _pending;
    if (!active || busy || pending == null) return;
    busy = true;
    error = null;
    _notify();
    try {
      final result = await receipts.updateRefundReceipt(
          donationId, pending.current, pending.state,
          reason: pending.reason, proofId: pending.proofId);
      if (!active) return;
      value = result;
      _pending = null;
    } on DonationWriteFailure catch (cause) {
      if (!active) return;
      if (cause.problem == DonationWriteProblem.unresolved) {
        error = AppStrings.donationUncertain;
      } else {
        _pending = null;
        value = null;
        error = cause.problem == DonationWriteProblem.staleVersion
            ? AppStrings.donationReviewVersion
            : cause.message ?? AppStrings.rejected;
      }
    } catch (_) {
      if (active) error = AppStrings.donationUncertain;
    } finally {
      busy = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _pending = null;
    super.dispose();
  }
}
