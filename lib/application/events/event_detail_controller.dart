import '../../domain/models/event_detail.dart';
import '../../domain/models/event_options.dart';
import '../../domain/models/event_reminder.dart';
import '../../domain/repositories/event_feature_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import 'event_calendar.dart';
import 'event_state.dart';

class EventDetailController extends EventState {
  EventDetailController(this.clanId, this.eventId, this.repository);
  final int clanId, eventId;
  final EventFeatureRepository repository;
  EventDetail? event;
  EventPlace? place;
  EventMember? member;
  bool? owner;
  String? ownerError, placeError, reminderError;
  List<EventReminder> reminders = const [];

  Future<void> open() => run(_read);

  Future<void> _read() async {
    event = await repository.detail(clanId, eventId);
    if (!active) return;
    ownerError = null;
    try {
      owner = await repository.isOwner(clanId);
    } catch (cause) {
      owner = null;
      ownerError = displayError(cause);
    }
    await _extras();
  }

  Future<void> _extras() async {
    final current = event;
    if (current == null || !active) return;
    place = null;
    placeError = null;
    member = null;
    reminderError = null;
    reminders = const [];
    if (current.locationId != null) {
      try {
        place = await repository.place(clanId, current.locationId!);
      } catch (cause) {
        placeError = displayError(cause);
      }
    }
    if (current.memberId != null && active) {
      try {
        for (var page = 0; page < 100 && active; page++) {
          final result = await repository.members(clanId, '', page);
          for (final item in result.items) {
            if (item.id == current.memberId && item.treeId == current.treeId) member = item;
          }
          if (member != null || result.last) break;
        }
      } catch (_) {
        // A hidden/missing profile must not be inferred or shown by name.
      }
    }
    if (owner == true && active) {
      try {
        reminders = await repository.reminders(clanId, eventId);
      } catch (cause) {
        reminderError = displayError(cause);
      }
    }
  }

  Future<void> publish() => run(() async {
    final current = event;
    if (owner != true || current == null || current.status != 'DRAFT') return;
    if (current.startTime == null) {
      error = AppStrings.publishStart; return;
    }
    if (current.type == 'MEMORIAL' && current.memberId == null) {
      error = AppStrings.publishMember; return;
    }
    if (current.type == 'MEMORIAL' && member?.lifeStatus == 'ALIVE') {
      error = AppStrings.aliveMember; return;
    }
    final start = EventCalendar.parse(current.startTime);
    if (start == null || EventCalendar.dayKey(start).compareTo(
        EventCalendar.dayKey(EventCalendar.vietnamNow())) < 0) {
      error = AppStrings.publishPast; return;
    }
    if (place?.visibility == 'PRIVATE') {
      error = AppStrings.locationPrivate; return;
    }
    event = await repository.publish(current);
    if (active) await _extras();
  });

  Future<bool> saveReminder(String name, int minutes, bool enabled, EventReminder? original) async {
    var saved = false;
    await run(() async {
      final current = event;
      if (owner != true || current == null || current.status == 'CANCELLED') return;
      if (name.trim().isEmpty || name.length > 255 || minutes < 0 || minutes > 43200) {
        error = AppStrings.reminderInvalid; return;
      }
      await repository.saveReminder(current, name, minutes, enabled, original: original);
      saved = true;
      if (active) await _read();
    });
    return saved;
  }
}
