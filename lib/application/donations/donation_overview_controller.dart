import 'package:flutter/foundation.dart';

import '../../domain/failure.dart';
import '../../domain/models/donation.dart';
import '../../domain/models/page_data.dart';
import '../../domain/repositories/donation_repository.dart';
import '../../shared_ui/constants/app_strings.dart';

class CampaignOverview {
  const CampaignOverview(this.campaign, this.summary, this.error);
  final DonationCampaign campaign;
  final DonationSummary? summary;
  final String? error;
}

/// Read-only overview. A total is available only after every page and summary
/// have succeeded. No payment or bank balance is inferred from registration.
class DonationOverviewController extends ChangeNotifier {
  DonationOverviewController(this.repository, {this.eventId});
  final DonationRepository repository;
  final int? eventId;
  bool _disposed = false;
  int _generation = 0;
  bool loading = false;
  String? error;
  String? personalError;
  bool owner = false;
  String? ownerError, ledgerError;
  int? ownerPending;
  List<CampaignOverview> campaigns = const [];
  List<Donation> mine = const [];

  bool _current(int generation) =>
      !_disposed && repository.sessionActive && generation == _generation;

  Future<List<T>> _all<T>(Future<PageData<T>> Function(int) fetch,
      int Function(T) id, int generation) async {
    final values = <int, T>{};
    for (var page = 0; page < 100; page++) {
      final result = await fetch(page);
      if (!_current(generation)) {
        throw const AppFailure(AppStrings.sessionChanged);
      }
      for (final item in result.items) {
        values[id(item)] = item;
      }
      if (result.last) return List.unmodifiable(values.values);
    }
    throw const AppFailure(AppStrings.donationOverviewLimit);
  }

  int? get totalRecorded {
    if (loading ||
        error != null ||
        campaigns.any((item) => item.summary == null)) {
      return null;
    }
    return campaigns.fold<int>(
        0, (total, item) => total + item.summary!.netRecordedReceived);
  }

  int? get personalRecorded {
    if (loading ||
        personalError != null ||
        mine.any((d) =>
            d.origin == 'MVP_RECORDED' &&
            d.status == 'SUCCESS' &&
            d.confirmedAmount == null)) {
      return null;
    }
    return mine
        .where((d) => d.origin == 'MVP_RECORDED' && d.status == 'SUCCESS')
        .fold<int>(0, (total, d) => total + d.confirmedAmount!);
  }

  int? get personalPending => loading || personalError != null
      ? null
      : mine
          .where((d) => d.pending)
          .fold<int>(0, (total, d) => total + d.declaredAmount);

  List<DonationCampaign> get acceptingCampaigns => loading || error != null
      ? const []
      : List.unmodifiable(campaigns
          .map((row) => row.campaign)
          .where((campaign) => campaign.acceptsDonation));

  String? campaignName(int? id) {
    for (final item in campaigns) {
      if (item.campaign.id == id) return item.campaign.name;
    }
    return null;
  }

  Future<void> open() async {
    if (_disposed || !repository.sessionActive) return;
    final generation = ++_generation;
    loading = true;
    error = null;
    personalError = null;
    owner = false;
    ownerError = null;
    ledgerError = null;
    ownerPending = null;
    campaigns = const [];
    mine = const [];
    notifyListeners();
    try {
      final items =
          await _all(repository.campaigns, (item) => item.id, generation);
      final selected =
          items.where((c) => eventId == null || c.eventId == eventId);
      final rows = <CampaignOverview>[];
      for (final item in selected) {
        if (!_current(generation)) return;
        try {
          final summary = await repository.summary(item.id);
          rows.add(CampaignOverview(item, summary, null));
        } catch (cause) {
          rows.add(CampaignOverview(item, null, displayError(cause)));
        }
      }
      if (_current(generation)) campaigns = List.unmodifiable(rows);
    } catch (cause) {
      if (_current(generation)) error = displayError(cause);
    }
    try {
      if (!_current(generation)) return;
      final all = await _all(repository.mine, (item) => item.id, generation);
      if (_current(generation)) {
        final ids = campaigns.map((item) => item.campaign.id).toSet();
        if (eventId != null && error != null) {
          personalError = error;
        } else {
          mine = List.unmodifiable(
              all.where((d) => eventId == null || ids.contains(d.campaignId)));
        }
      }
    } catch (cause) {
      if (_current(generation)) personalError = displayError(cause);
    }
    try {
      if (!_current(generation)) return;
      final allowed = await repository.isOwner();
      if (!_current(generation)) return;
      owner = allowed;
      if (allowed && (eventId == null || error == null)) {
        try {
          final ledger =
              await _all(repository.ledger, (item) => item.id, generation);
          if (!_current(generation)) return;
          final ids = campaigns.map((item) => item.campaign.id).toSet();
          ownerPending = ledger
              .where((item) =>
                  item.pending &&
                  (eventId == null || ids.contains(item.campaignId)))
              .fold<int>(0, (sum, item) => sum + item.declaredAmount);
        } catch (cause) {
          if (_current(generation)) ledgerError = displayError(cause);
        }
      }
    } catch (cause) {
      if (_current(generation)) ownerError = displayError(cause);
    } finally {
      if (_current(generation)) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
