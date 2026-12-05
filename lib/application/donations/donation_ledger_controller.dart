import 'package:flutter/foundation.dart';

import '../../domain/models/donation.dart';
import '../../domain/repositories/donation_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../common/paged_controller.dart';

class DonationLedgerController extends ChangeNotifier {
  DonationLedgerController(this.repository)
      : pages = PagedController(repository.ledger);
  final DonationRepository repository;
  final PagedController<Donation> pages;
  List<DonationCampaign> campaigns = const [];
  bool owner = false;
  bool busy = false;
  bool _disposed = false;
  String? error;
  bool get active => !_disposed && repository.sessionActive;

  Future<void> open() async {
    if (!active || busy) return;
    busy = true;
    owner = false;
    error = null;
    campaigns = const [];
    notifyListeners();
    try {
      final allowed = await repository.isOwner();
      if (!active) return;
      owner = allowed;
      if (!owner) return;
      await pages.refresh();
      final found = <int, DonationCampaign>{};
      for (var page = 0; page < 100 && active; page++) {
        final result = await repository.campaigns(page);
        if (!active) return;
        for (final item in result.items) {
          found[item.id] = item;
        }
        if (result.last) {
          campaigns = List.unmodifiable(found.values);
          break;
        }
        if (page == 99) error = AppStrings.donationOverviewLimit;
      }
    } catch (cause) {
      if (active) error = displayError(cause);
    } finally {
      busy = false;
      if (active) notifyListeners();
    }
  }

  String? name(int? id) {
    for (final campaign in campaigns) {
      if (campaign.id == id) return campaign.name;
    }
    return null;
  }

  @override
  void dispose() {
    _disposed = true;
    pages.dispose();
    super.dispose();
  }
}
