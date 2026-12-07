import 'package:flutter/foundation.dart';
import '../../domain/models/donation.dart';
import '../../domain/models/page_data.dart';
import '../../domain/failure.dart';
import '../../domain/repositories/donation_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../common/paged_controller.dart';

class DonationDetailController extends ChangeNotifier {
  DonationDetailController(this.repository, this.id,
      {DateTime Function()? now, int? targetIssueId})
      : _now = now ?? DateTime.now,
        history = PagedController((page) => targetIssueId == null
            ? repository.history(id, page)
            : _issue(repository, id, targetIssueId)) {
    _startedAt = _now();
  }

  static Future<PageData<DonationEntry>> _issue(
      DonationRepository repository, int id, int issueId) async {
    for (var page = 0; page < 100; page++) {
      if (!repository.sessionActive) {
        throw const AppFailure(AppStrings.sessionExpired);
      }
      final batch = await repository.history(id, page);
      if (!repository.sessionActive) {
        throw const AppFailure(AppStrings.sessionExpired);
      }
      for (final entry in batch.items) {
        if (entry.id == issueId && entry.kind == 'OPEN_ISSUE') {
          return PageData<DonationEntry>([entry], last: true);
        }
      }
      if (batch.last) break;
    }
    throw const AppFailure(AppStrings.notFound);
  }

  final DonationRepository repository;
  final int id;
  final DateTime Function() _now;
  late final DateTime _startedAt;
  final PagedController<DonationEntry> history;
  Donation? donation;
  DonationInstructions? instructions;
  bool busy = false;
  bool _disposed = false;
  String? error;
  int _polls = 0;
  bool get active => !_disposed && repository.sessionActive;
  bool get expired => instructions?.expiredAt(_now()) ?? false;
  bool get canPoll =>
      active &&
      !busy &&
      error == null &&
      donation?.pending == true &&
      instructions != null &&
      !expired &&
      _polls < 525 &&
      _now().isBefore(_startedAt.add(const Duration(minutes: 35)));

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> open() async {
    await refresh();
    if (active && donation != null) await history.start();
  }

  Future<void> refresh({bool automatic = false}) async {
    if (!active || busy || (automatic && !canPoll)) return;
    if (automatic) _polls++;
    busy = true;
    error = null;
    _notify();
    var resolved = false;
    try {
      final next = await repository.detail(id);
      if (!active) return;
      final previous = donation;
      donation = next;
      resolved = true;
      if (!next.pending || next.donorId != repository.userId) {
        instructions = null;
      } else if (instructions == null) {
        final result = await repository.instructions(id);
        if (!active) return;
        if (result.amount != next.declaredAmount) {
          error = AppStrings.invalidResponse;
        } else {
          instructions = result;
        }
      } else if (instructions!.amount != next.declaredAmount) {
        instructions = null;
        error = AppStrings.invalidResponse;
      }
      if (previous == null || previous.version != next.version) {
        await history.refresh();
      }
    } catch (e) {
      if (active) {
        error = displayError(e);
        if (!resolved) {
          donation = null;
          instructions = null;
        }
      }
    } finally {
      busy = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    history.dispose();
    super.dispose();
  }
}
