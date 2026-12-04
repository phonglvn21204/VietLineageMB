import 'dart:async';
import '../../domain/failure.dart';
import '../../domain/models/guest_event.dart';
import '../../domain/repositories/guest_event_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import 'event_state.dart';

/// Scoped to one route/slug. Grant and public results never enter account storage.
class GuestEventsController extends EventState {
  GuestEventsController(this.slug, this.repository);
  final String slug;
  final GuestEventRepository repository;
  WebsiteGrant? _grant;
  Timer? _expiry;
  int _epoch = 0;
  List<GuestEvent> items = const [];
  GuestEvent? selected;
  bool needsCode = false;

  void _clear() {
    items = const [];
    selected = null;
  }

  void _expire() {
    _epoch++;
    _grant = null;
    _clear();
    needsCode = true;
    error = AppStrings.guestExpired;
    changed();
  }

  void _scheduleExpiry(WebsiteGrant grant) {
    _expiry?.cancel();
    _expiry =
        Timer(grant.expiresAt.difference(DateTime.now().toUtc()), _expire);
  }

  Future<void> _load({int? eventId}) async {
    _clear();
    changed();
    final epoch = _epoch;
    if (_grant?.expired == true) {
      _expire();
      return;
    }
    try {
      final result = await repository.events(slug, grant: _grant);
      if (!active || epoch != _epoch) return;
      items = List.unmodifiable(result);
      needsCode = false;
      if (eventId != null) {
        for (final event in items) {
          if (event.id == eventId) selected = event;
        }
        if (selected == null) error = AppStrings.noticeUnavailable;
      }
    } catch (cause) {
      if (!active || epoch != _epoch) return;
      if (cause is GuestAccessDenied) {
        _grant = null;
        _expiry?.cancel();
        needsCode = true;
      }
      error = displayError(cause);
    }
  }

  Future<void> open() => run(() => _load(eventId: selected?.id));

  Future<void> unlock(String code) => run(() async {
        _epoch++;
        _clear();
        _grant = null;
        _expiry?.cancel();
        needsCode = true;
        changed();
        final epoch = _epoch;
        final grant = await repository.exchange(slug, code);
        if (!active || epoch != _epoch) return;
        _grant = grant;
        _scheduleExpiry(grant);
        await _load();
      });

  Future<void> detail(int id) => run(() => _load(eventId: id));
  void closeDetail() {
    selected = null;
    changed();
  }

  @override
  void dispose() {
    _expiry?.cancel();
    _epoch++;
    _grant = null;
    _clear();
    super.dispose();
  }
}
