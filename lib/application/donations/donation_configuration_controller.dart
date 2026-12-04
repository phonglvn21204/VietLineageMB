import 'package:flutter/foundation.dart';
import '../../domain/failure.dart';
import '../../domain/models/donation.dart';
import '../../domain/models/donation_configuration.dart';
import '../../domain/models/event_detail.dart';
import '../../domain/models/page_data.dart';
import '../../domain/repositories/donation_configuration_repository.dart';
import '../../domain/repositories/event_feature_repository.dart';
import '../../shared_ui/constants/app_strings.dart';

class DonationConfigurationController extends ChangeNotifier {
  DonationConfigurationController(this.repository, this.events,
      {this.campaignId, this.fundOnly = false});
  final DonationConfigurationRepository repository;
  final EventFeatureRepository events;
  final int? campaignId;
  final bool fundOnly;
  List<FundAccount> funds = const [];
  List<EventDetail> eventOptions = const [];
  DonationCampaign? original;
  bool busy = false, owner = false, blocked = false, _disposed = false;
  String? error;
  bool get active => !_disposed && repository.sessionActive;
  bool get canSave => active && owner && !busy && !blocked && error == null;

  void _notify() {
    if (active) notifyListeners();
  }

  Future<List<T>> _all<T>(
      Future<PageData<T>> Function(int) read, int Function(T) id) async {
    final found = <int, T>{};
    for (var page = 0; page < 100; page++) {
      final result = await read(page);
      if (!active) throw const AppFailure(AppStrings.sessionChanged);
      for (final item in result.items) {
        found[id(item)] = item;
      }
      if (result.last) return List.unmodifiable(found.values);
    }
    throw const AppFailure(AppStrings.donationOverviewLimit);
  }

  Future<void> open() async {
    if (!active || busy) return;
    busy = true;
    owner = false;
    error = null;
    funds = const [];
    eventOptions = const [];
    original = null;
    _notify();
    try {
      final allowed = await repository.isOwner();
      if (!active) return;
      if (!allowed) throw const AppFailure(AppStrings.forbidden);
      final accounts = await _all(repository.funds, (item) => item.id);
      final item =
          campaignId == null ? null : await repository.campaign(campaignId!);
      final options = fundOnly || (item != null && item.status != 'DRAFT')
          ? <EventDetail>[]
          : await _all((page) => events.allEvents(repository.clanId, page),
              (item) => item.id);
      if (!active) return;
      if (options.any((e) => e.clanId != repository.clanId)) {
        throw const AppFailure(AppStrings.scopeMismatch);
      }
      owner = true;
      original = item;
      funds = accounts;
      eventOptions =
          options.where((e) => e.status != 'CANCELLED').toList(growable: false);
      blocked = false;
    } catch (cause) {
      if (active) error = displayError(cause);
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<T?> _save<T>(Future<T> Function() write) async {
    if (!canSave) return null;
    busy = true;
    _notify();
    try {
      final result = await write();
      return active ? result : null;
    } catch (cause) {
      if (active) {
        error = displayError(cause);
        blocked = true;
      }
      return null;
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<FundAccount?> saveFund(FundAccountInput input,
          {FundAccount? original}) =>
      _save(() => repository.saveFund(input, original: original));

  Future<DonationCampaign?> saveCampaign(CampaignInput input) =>
      _save(() => repository.saveCampaign(input, original: original));

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
