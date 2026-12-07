import 'package:flutter/foundation.dart';

import '../../domain/models/donation.dart';
import '../../domain/failure.dart';
import '../../domain/models/donation_notice.dart';
import '../../domain/repositories/donation_notice_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../common/paged_controller.dart';

class DonationNoticeController extends ChangeNotifier {
  DonationNoticeController(this.repository, {this.loadCampaign})
      : pages = PagedController(repository.inbox);
  final Future<DonationCampaign> Function(int clanId, int campaignId)?
      loadCampaign;
  final DonationNoticeRepository repository;
  final PagedController<DonationNotice> pages;
  int? unreadCount;
  bool busy = false;
  bool _disposed = false;
  String? error;

  bool get active => !_disposed && repository.sessionActive;

  void _notify() {
    if (active) notifyListeners();
  }

  Future<void> _count() async {
    unreadCount = null;
    try {
      final value = await repository.unreadCount();
      if (active) unreadCount = value;
    } catch (cause) {
      if (active) error = displayError(cause);
    }
  }

  Future<void> open() async {
    if (!active || busy) return;
    busy = true;
    error = null;
    _notify();
    try {
      await Future.wait([pages.refresh(), _count()]);
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> markRead(DonationNotice notice) async {
    if (!active || busy || !notice.unread) return;
    busy = true;
    error = null;
    _notify();
    try {
      await repository.markRead(notice.id);
      if (active) await Future.wait([pages.refresh(), _count()]);
    } catch (cause) {
      if (active) error = displayError(cause);
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<Donation?> resolve(DonationNotice notice) async {
    if (!active || busy) return null;
    busy = true;
    error = null;
    _notify();
    try {
      final id = notice.donationId;
      if (id == null) throw const AppFailure(AppStrings.invalidResponse);
      final value = await repository.resolve(id);
      if (notice.clanId != null && value.clanId != notice.clanId) {
        throw const AppFailure(AppStrings.scopeMismatch);
      }
      return active ? value : null;
    } catch (cause) {
      if (active) error = displayError(cause);
      return null;
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<DonationCampaign?> resolveCampaign(int clanId, int id) async {
    if (!active || busy || loadCampaign == null) return null;
    busy = true;
    error = null;
    _notify();
    try {
      final value = await loadCampaign!(clanId, id);
      if (value.clanId != clanId || value.id != id) {
        throw const AppFailure(AppStrings.scopeMismatch);
      }
      return active ? value : null;
    } catch (cause) {
      if (active) error = displayError(cause);
      return null;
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
