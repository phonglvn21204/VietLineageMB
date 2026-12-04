import 'package:flutter/foundation.dart';
import '../../domain/models/donation.dart';
import '../../domain/repositories/donation_repository.dart';
import '../../shared_ui/constants/app_strings.dart';

class CampaignController extends ChangeNotifier {
  CampaignController(this.repository, this.id);
  final DonationRepository repository;
  final int id;
  DonationCampaign? campaign;
  DonationSummary? summary;
  bool busy = false;
  bool _disposed = false;
  String? error;
  DonationInput? _intent;

  bool get active => !_disposed && repository.sessionActive;
  bool get uncertain => _intent != null;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> open() async {
    if (!active || busy) return;
    busy = true;
    error = null;
    _notify();
    try {
      final next = await repository.campaign(id);
      final totals = await repository.summary(id);
      if (!active) return;
      campaign = next;
      summary = totals;
    } catch (e) {
      if (active) error = displayError(e);
    } finally {
      busy = false;
      _notify();
    }
  }

  /// On uncertain outcome the original input remains immutable until replay.
  Future<int?> submit(String amount, String message) async {
    if (!active || busy) return null;
    final current = campaign;
    final parsed = DonationInput.parseAmount(amount);
    if (_intent == null &&
        (current == null ||
            !current.acceptsDonation ||
            parsed == null ||
            !DonationInput.validMessage(message))) {
      return null;
    }
    final input = _intent ??
        DonationInput(
          amount: parsed!,
          campaignVersion: current!.version,
          fundVersion: current.fundAccountVersion!,
          message: message.trim(),
        );
    _intent = input;
    busy = true;
    error = null;
    _notify();
    try {
      final result = await repository.create(id, input);
      if (!active) return null;
      _intent = null;
      return result.id;
    } on DonationWriteFailure catch (e) {
      if (!active) return null;
      if (e.problem == DonationWriteProblem.staleVersion) {
        _intent = null;
        try {
          campaign = await repository.campaign(id);
          summary = await repository.summary(id);
        } catch (_) {
          campaign = null;
          summary = null;
        }
        error = AppStrings.donationReviewVersion;
      } else if (e.problem == DonationWriteProblem.rejected) {
        _intent = null;
        error = e.message ?? AppStrings.rejected;
      } else {
        error = AppStrings.donationUncertain;
      }
    } catch (e) {
      if (active) {
        error = displayError(e);
        // Domain layer cannot assume a failed HTTP call did not write.
        // Keep the exact body until user receives an acknowledged result.
      }
    } finally {
      busy = false;
      _notify();
    }
    return null;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
