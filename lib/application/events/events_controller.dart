import '../../domain/models/event_detail.dart';
import '../../domain/repositories/event_feature_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import 'event_calendar.dart';
import 'event_state.dart';

class EventsController extends EventState {
  EventsController(this.clanId, this.repository);
  final int clanId;
  final EventFeatureRepository repository;
  DateTime month = EventCalendar.month(EventCalendar.vietnamNow());
  DateTime? selectedDay;
  String? type, status;
  bool? owner;
  String? ownerError;
  bool calendar = true;
  bool unscheduledOnly = false;
  List<EventDetail> items = const [];

  List<EventDetail> get visible => selectedDay == null ? items :
      items.where((event) => EventCalendar.covers(event, selectedDay!)).toList();

  Future<void> open() async {
    if (busy) return;
    await run(() async {
      ownerError = null;
      try {
        owner = await repository.isOwner(clanId);
      } catch (cause) {
        owner = null;
        ownerError = displayError(cause);
      }
      await _load();
    });
  }

  Future<void> _load() async {
    if (!active) return;
    items = const [];
    changed();
    final found = <int, EventDetail>{};
    for (var page = 0; page < 100; page++) {
      final result = unscheduledOnly
        ? await repository.allEvents(clanId, page, type: type, status: status)
        : await repository.month(clanId, page, EventCalendar.from(month),
            EventCalendar.to(month), type: type, status: status);
      if (!active) return;
      for (final event in result.items) {
        if (!unscheduledOnly || event.startTime == null) found[event.id] = event;
      }
      if (result.last) {
        items = List.unmodifiable(found.values);
        return;
      }
    }
    items = List.unmodifiable(found.values);
    error = AppStrings.monthLimit;
  }

  Future<void> move(int delta) async {
    if (busy) return;
    final next = EventCalendar.shift(month, delta);
    if (next.year < 1900 || next.year > 2098) return;
    month = next;
    selectedDay = null;
    await run(_load);
  }

  Future<void> today() async {
    if (busy) return;
    month = EventCalendar.month(EventCalendar.vietnamNow());
    selectedDay = null;
    await run(_load);
  }

  Future<void> filters({String? nextType, String? nextStatus}) async {
    if (busy) return;
    type = nextType;
    status = nextStatus;
    selectedDay = null;
    await run(_load);
  }

  void selectDay(DateTime? day) {
    selectedDay = day;
    changed();
  }

  Future<void> showUnscheduled() async {
    if (busy) return;
    unscheduledOnly = !unscheduledOnly;
    selectedDay = null;
    await run(_load);
  }

  void toggleCalendar() {
    calendar = !calendar;
    changed();
  }
}
