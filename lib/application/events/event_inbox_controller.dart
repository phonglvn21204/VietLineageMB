import '../../domain/models/event_detail.dart';
import '../../domain/models/event_reminder.dart';
import '../../domain/repositories/event_feature_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../common/paged_controller.dart';
import 'event_state.dart';

/// Account-wide inbox; never infer a clan from the current workspace.
class EventInboxController extends EventState {
  EventInboxController(this.repository)
      : pages = PagedController<EventNotice>(repository.inbox,
            identity: (notice) => notice.id);
  final EventFeatureRepository repository;
  final PagedController<EventNotice> pages;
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
