import '../../domain/models/event_detail.dart';
import '../../domain/models/clan.dart';
import '../../domain/models/page_data.dart';
import '../../domain/repositories/clan_repository.dart';
import '../../domain/utils/vietnamese_search.dart';
import '../../domain/models/event_reminder.dart';
import '../../domain/repositories/event_feature_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../common/paged_controller.dart';
import 'event_state.dart';

/// Account-wide inbox; never infer a clan from the current workspace.
class EventInboxController extends EventState {
  EventInboxController(this.repository, {this.clans}) {
    pages = PagedController<EventNotice>(_fetch, identity: (item) => item.id);
  }
  final EventFeatureRepository repository;
  final ClanRepository? clans;
  late final PagedController<EventNotice> pages;
  final _events = <int, EventDetail?>{};
  final _clans = <int, Clan>{};
  int _lookupGeneration = 0;
  bool lookupFailed = false;

  List<Clan> get availableClans => List.unmodifiable(_clans.values);
  EventDetail? eventFor(EventNotice notice) => _events[notice.eventId];
  String? clanName(EventNotice notice) =>
      _clans[eventFor(notice)?.clanId]?.name;
  String titleFor(EventNotice notice) =>
      eventFor(notice)?.name ??
      (notice.title.trim() == 'Event reminder'
          ? AppStrings.genericReminder
          : notice.title);
  bool matches(EventNotice notice,
      {required String query, required String filter, required int clanId}) {
    final event = eventFor(notice);
    return (clanId == 0 || event?.clanId == clanId) &&
        (filter.isEmpty ||
            (switch (filter) {
              'unread' => notice.status == 'SENT',
              'read' => notice.status == 'READ',
              _ => event?.type == filter,
            })) &&
        foldVietnamese(titleFor(notice)).contains(foldVietnamese(query.trim()));
  }

  int get unreadCount =>
      pages.items.where((notice) => notice.status == 'SENT').length;

  Future<PageData<EventNotice>> _fetch(int page) async {
    if (page == 0) {
      _lookupGeneration++;
      _events.clear();
      _clans.clear();
      lookupFailed = false;
    }
    final generation = _lookupGeneration;
    bool current() => active && generation == _lookupGeneration;
    final result = await repository.inbox(page);
    // Resolve only loaded notices; never label an unknown event as belonging
    // to the currently selected workspace. Production resolver rechecks scope.
    if (clans != null) {
      for (final notice in result.items) {
        if (!current()) return result;
        if (_events.containsKey(notice.eventId)) continue;
        try {
          final event = await repository.resolveNotice(notice.eventId);
          if (!current()) return result;
          if (event == null) {
            lookupFailed = true;
            _events[notice.eventId] = null;
            continue;
          }
          var clan = _clans[event.clanId];
          clan ??= await clans!.clan(event.clanId);
          if (!current()) return result;
          if (clan.id != event.clanId) {
            lookupFailed = true;
            continue;
          }
          _clans[clan.id] = clan;
          _events[notice.eventId] = event;
        } catch (_) {
          if (current()) lookupFailed = true;
        }
      }
    }
    return result;
  }

  Future<void> readLoaded() => run(() async {
        final ids = pages.items
            .where((item) => item.status == 'SENT')
            .map((item) => item.id)
            .toList();
        try {
          for (final id in ids) {
            if (!active) return;
            await repository.markRead(id);
          }
        } finally {
          if (active) await pages.refresh();
        }
      });
  List<EventPreference> preferences = const [];
  bool preferencesLoading = false;
  String? preferencesError;

  Future<void> open() async {
    await Future.wait([pages.start(), loadPreferences()]);
  }

  Future<void> loadPreferences() async {
    if (preferencesLoading || !active) return;
    preferencesLoading = true;
    preferencesError = null;
    changed();
    try {
      final result = await repository.preferences();
      if (active) preferences = result;
    } catch (cause) {
      if (active) preferencesError = displayError(cause);
    } finally {
      if (active) {
        preferencesLoading = false;
        changed();
      }
    }
  }

  Future<void> setPreference(EventPreference preference, bool enabled) =>
      run(() async {
        final result = await repository.setPreference(preference.type, enabled);
        if (active) {
          preferences = [
            for (final item in preferences)
              item.type == result.type ? result : item
          ];
        }
      });

  Future<EventDetail?> resolve(EventNotice notice) async {
    EventDetail? found;
    await run(() async {
      final result = await repository.resolveNotice(notice.eventId);
      if (!active) return;
      if (result == null) {
        error = AppStrings.noticeUnavailable;
        return;
      }
      found = result;
    });
    return active ? found : null;
  }

  final Set<int> _marking = {};
  bool marking(int id) => _marking.contains(id);
  Future<void> read(int id) async {
    if (!active || !_marking.add(id)) return;
    changed();
    try {
      await repository.markRead(id);
      if (!active) return;
      final updated = pages.replaceFirst(
        (notice) => notice.id == id,
        (notice) => EventNotice(
          id: notice.id,
          eventId: notice.eventId,
          title: notice.title,
          status: 'READ',
          createdAt: notice.createdAt,
        ),
      );
      if (!updated) await pages.refresh();
    } catch (cause) {
      if (active) error = displayError(cause);
    } finally {
      _marking.remove(id);
      changed();
    }
  }

  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }
}
