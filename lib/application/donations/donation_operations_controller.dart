import 'package:flutter/foundation.dart';
import '../../domain/models/donation.dart';
import '../../domain/models/donation_operation.dart';
import '../../domain/models/donation_sandbox.dart';
import '../../domain/models/page_data.dart';
import '../../domain/repositories/donation_sandbox_repository.dart';
import '../../domain/failure.dart';
import '../../domain/repositories/donation_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../common/paged_controller.dart';

class DonationOperationsController extends ChangeNotifier {
  DonationOperationsController(this.repository, this.id,
      {this.paymentOnly = false, this.targetRefundId}) {
    refunds = PagedController(_refundPage);
  }
  final DonationRepository repository;
  final int id;
  final bool paymentOnly;
  final int? targetRefundId;
  late final PagedController<RefundRequest> refunds;
  Donation? donation;
  bool owner = false, busy = false, _disposed = false;
  bool sandboxEnabled = false, sandboxPaymentEnabled = false;
  final _manualAllowed = <(int, int), bool>{};
  ({Donation donation, RefundRequest? request})? _sandboxReview;
  ({
    Donation donation,
    RefundRequest? request,
    int? amount,
    String? sender
  })? _sandboxPending;
  bool get sandboxUncertain => _sandboxPending != null;
  DonationSandboxRepository? get _sandbox {
    final source = repository;
    return source is DonationSandboxRepository
        ? source as DonationSandboxRepository
        : null;
  }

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
    sandboxEnabled = false;
    sandboxPaymentEnabled = false;
    _manualAllowed.clear();
    ownerError = null;
    if (paymentOnly) return;
    try {
      final allowed = await repository.isOwner();
      if (active) owner = allowed;
    } catch (cause) {
      if (active) ownerError = displayError(cause);
    }
    final source = _sandbox;
    if (active && source != null && donor) {
      try {
        final state = await source.sandboxPayment(current);
        if (active) sandboxPaymentEnabled = state.enabled;
      } catch (_) {
        sandboxPaymentEnabled = false;
      }
    }
    if (active && owner && source != null) {
      try {
        final allowed = await source.sandboxAvailable(current);
        if (active) sandboxEnabled = allowed;
      } catch (_) {
        sandboxEnabled = false;
      }
    }
    if (active) await refunds.refresh();
  }

  Future<void> open() async {
    if (!active || busy || uncertain) return;
    busy = true;
    error = null;
    donation = null;
    owner = false;
    sandboxEnabled = false;
    sandboxPaymentEnabled = false;
    _manualAllowed.clear();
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

  Future<List<DonationEntry>> completedTransfers(RefundRequest request) async {
    final result = <DonationEntry>[];
    final seen = <int>{};
    for (var page = 0; page < 100; page++) {
      if (!active) throw StateError(AppStrings.sessionExpired);
      final batch = await repository.history(id, page);
      if (!active) throw StateError(AppStrings.sessionExpired);
      result.addAll(batch.items.where((entry) =>
          entry.completedRefundFor(request.id) && seen.add(entry.id)));
      if (batch.last) return List.unmodifiable(result);
    }
    throw StateError(AppStrings.invalidResponse);
  }

  Future<PageData<RefundRequest>> _refundPage(int page) async {
    final current = donation;
    final target = targetRefundId;
    final result = target == null
        ? await repository.refunds(id, page)
        : PageData<RefundRequest>([await _freshRequest(target)], last: true);
    final source = _sandbox;
    if (current != null && owner && source != null && active) {
      final decisions = <(int, int), bool>{};
      for (final child in result.items.where((item) => item.reserved)) {
        try {
          final attempts = await source.refundAttempts(current, child);
          decisions[(child.id, child.version)] =
              attempts.every((item) => item.status == 'CONFIRMED');
        } catch (_) {
          decisions[(child.id, child.version)] = false;
        }
        if (!active || !identical(current, donation)) return result;
      }
      _manualAllowed.addAll(decisions);
    }
    return result;
  }

  bool manualRefundAllowed(RefundRequest child) =>
      _sandbox == null || _manualAllowed[(child.id, child.version)] == true;

  Future<RefundRequest> _freshRequest(int requestId) async {
    for (var page = 0; page < 100; page++) {
      final batch = await repository.refunds(id, page);
      if (!active) throw const AppFailure(AppStrings.sessionExpired);
      for (final child in batch.items) {
        if (child.id == requestId) return child;
      }
      if (batch.last) break;
    }
    throw const AppFailure(AppStrings.notFound);
  }

  Future<({Donation donation, RefundRequest? request, SandboxState state})>
      _freshSandbox(RefundRequest? request) async {
    final source = _sandbox;
    if (!active || source == null || (paymentOnly && request != null)) {
      throw const AppFailure(AppStrings.sandboxUnavailable);
    }
    final current = await repository.detail(id);
    if (!active) throw const AppFailure(AppStrings.sessionExpired);
    if (request == null) {
      if (current.donorId != repository.userId) {
        throw const AppFailure(AppStrings.forbidden);
      }
      final state = await source.sandboxPayment(current);
      if (!active) throw const AppFailure(AppStrings.sessionExpired);
      return (
        donation: current,
        request: null,
        state: SandboxState(
            enabled: state.enabled,
            attempts: state.attempts,
            canStart: current.pending)
      );
    }
    if (!owner || !await repository.isOwner()) {
      throw const AppFailure(AppStrings.forbidden);
    }
    final child = await _freshRequest(request.id);
    final state = await source.sandboxRefunds(current, child);
    if (!active) throw const AppFailure(AppStrings.sessionExpired);
    return (
      donation: current,
      request: child,
      state: SandboxState(
          enabled: state.enabled,
          attempts: state.attempts,
          maxAmount: child.outstanding,
          canStart: child.reserved)
    );
  }

  Future<SandboxState> sandboxState([RefundRequest? request]) async {
    final fresh = await _freshSandbox(request);
    if (paymentOnly && active) donation = fresh.donation;
    _sandboxReview = (donation: fresh.donation, request: fresh.request);
    return fresh.state;
  }

  bool sandboxRetryFor(RefundRequest? request) =>
      _sandboxPending != null && _sandboxPending!.request?.id == request?.id;

  String? sandboxPendingInput(RefundRequest? request) {
    if (!sandboxRetryFor(request)) return null;
    return _sandboxPending!.sender ?? _sandboxPending!.amount?.toString();
  }

  Future<void> simulateSandbox(String input, [RefundRequest? request]) async {
    final source = _sandbox;
    if (!active ||
        busy ||
        uncertain ||
        (request == null ? !donor : !owner) ||
        source == null ||
        donation == null) {
      throw const AppFailure(AppStrings.sandboxUnavailable);
    }
    final amount = request == null ? null : DonationInput.parseAmount(input);
    if ((request == null && !RegExp(r'^[0-9]{6,32}$').hasMatch(input)) ||
        (request != null && amount == null)) {
      throw const AppFailure(AppStrings.badRequest);
    }
    final previous = _sandboxPending;
    if (previous != null &&
        (previous.request?.id != request?.id ||
            previous.amount != amount ||
            previous.sender != (request == null ? input : null))) {
      throw const AppFailure(AppStrings.donationUncertain);
    }
    busy = true;
    _notify();
    try {
      final fresh = await _freshSandbox(request);
      if (!fresh.state.enabled) {
        throw const DonationWriteFailure(DonationWriteProblem.rejected,
            message: AppStrings.sandboxUnavailable);
      }
      final review = _sandboxReview;
      if (previous == null &&
          (review == null ||
              review.donation.version != fresh.donation.version ||
              review.request?.id != fresh.request?.id ||
              review.request?.version != fresh.request?.version)) {
        throw const DonationWriteFailure(DonationWriteProblem.staleVersion);
      }
      if (previous == null &&
          (request == null
              ? !fresh.state.paymentReady
              : !fresh.state.refundReady ||
                  amount! > fresh.request!.outstanding)) {
        throw const DonationWriteFailure(DonationWriteProblem.rejected,
            message: AppStrings.conflict);
      }
      final intent = previous ??
          (
            donation: fresh.donation,
            request: fresh.request,
            amount: amount,
            sender: request == null ? input : null
          );
      // Only exact, explicitly requested replay retains old versions.
      _sandboxPending = intent;
      if (intent.request == null) {
        await source.simulatePayment(intent.donation, intent.sender!);
      } else {
        await source.simulateRefund(
            intent.donation, intent.request!, intent.amount!);
      }
      if (!active) return;
      _sandboxPending = null;
      await _read();
    } on DonationWriteFailure catch (cause) {
      if (cause.problem != DonationWriteProblem.unresolved) {
        _sandboxPending = null;
        if (active) {
          try {
            await _read();
          } catch (_) {
            sandboxEnabled = false;
          }
        }
      }
      throw AppFailure(switch (cause.problem) {
        DonationWriteProblem.unresolved => AppStrings.donationUncertain,
        DonationWriteProblem.staleVersion => AppStrings.donationReviewVersion,
        _ => cause.message ?? AppStrings.rejected,
      });
    } finally {
      busy = false;
      _notify();
    }
  }

  bool allows(DonationOperation action, [RefundRequest? child]) =>
      active &&
      !busy &&
      !uncertain &&
      !sandboxUncertain &&
      !paymentOnly &&
      donation != null &&
      error == null &&
      (!(action == DonationOperation.releaseRefund ||
              action == DonationOperation.recordRefund) ||
          (child != null && manualRefundAllowed(child))) &&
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
    _sandboxPending = null;
    _sandboxReview = null;
    _manualAllowed.clear();
    super.dispose();
  }
}
