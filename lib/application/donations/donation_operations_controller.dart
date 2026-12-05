import 'package:flutter/foundation.dart';
import '../../domain/models/donation.dart';
import '../../domain/models/donation_operation.dart';
import '../../domain/models/donation_sandbox.dart';
import '../../domain/repositories/donation_sandbox_repository.dart';
import '../../domain/failure.dart';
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
  bool sandboxEnabled = false;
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
    ownerError = null;
    try {
      final allowed = await repository.isOwner();
      if (active) owner = allowed;
    } catch (cause) {
      if (active) ownerError = displayError(cause);
    }
    if (active && owner) {
      final source = _sandbox;
      if (source != null) {
        try {
          final allowed = await source.sandboxAvailable(current);
          if (active) sandboxEnabled = allowed;
        } catch (_) {
          // Unknown environment means no sandbox endpoint or tool.
          sandboxEnabled = false;
        }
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

  Future<SandboxState> sandboxState([RefundRequest? request]) async {
    final source = _sandbox;
    final current = donation;
    if (!active ||
        !owner ||
        !sandboxEnabled ||
        source == null ||
        current == null) {
      throw const AppFailure(AppStrings.sandboxUnavailable);
    }
    final result = request == null
        ? await source.sandboxPayment(current)
        : await source.sandboxRefunds(current, request);
    if (!active) throw const AppFailure(AppStrings.sessionExpired);
    return result;
  }

  bool sandboxRetryFor(RefundRequest? request) =>
      _sandboxPending != null && _sandboxPending!.request?.id == request?.id;

  String? sandboxPendingInput(RefundRequest? request) {
    if (!sandboxRetryFor(request)) return null;
    return _sandboxPending!.sender ?? _sandboxPending!.amount?.toString();
  }

  Future<void> simulateSandbox(String input, [RefundRequest? request]) async {
    final source = _sandbox;
    final current = donation;
    if (!active ||
        busy ||
        uncertain ||
        !owner ||
        !sandboxEnabled ||
        source == null ||
        current == null) {
      throw const AppFailure(AppStrings.sandboxUnavailable);
    }
    final amount = request == null ? null : DonationInput.parseAmount(input);
    if ((request == null && !RegExp(r'^[0-9]{6,32}$').hasMatch(input)) ||
        (request != null &&
            (amount == null || amount > request.outstanding) &&
            !sandboxRetryFor(request))) {
      throw const AppFailure(AppStrings.badRequest);
    }
    final previous = _sandboxPending;
    if (previous != null &&
        (previous.request?.id != request?.id ||
            previous.amount != amount ||
            previous.sender != (request == null ? input : null))) {
      throw const AppFailure(AppStrings.donationUncertain);
    }
    final intent = previous ??
        (
          donation: current,
          request: request,
          amount: amount,
          sender: request == null ? input : null
        );
    _sandboxPending = intent;
    busy = true;
    _notify();
    try {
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
    _sandboxPending = null;
    super.dispose();
  }
}
