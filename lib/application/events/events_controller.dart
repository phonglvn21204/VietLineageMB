import '../../domain/models/event_detail.dart';
import '../../domain/models/event_options.dart';
import '../../domain/models/vietnamese_search.dart';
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
  String? ownerError, placeError;
  bool calendar = true;
  bool unscheduledOnly = false;
  bool upcomingOnly = false;
  String query = '';
  List<EventDetail> _items = const [];
  List<EventDetail> _upcoming = const [];
  Map<int, EventPlace> _places = const {};
  bool _checkingOwner = false;
  bool _opening = false;
  int overviewRevision = 0;
  bool get controlsBusy => busy || _opening;
  int get filterCount =>
      (type == null ? 0 : 1) + (upcomingOnly || status == null ? 0 : 1);
  bool get hasSearch => query.trim().isNotEmpty;

  List<EventDetail> get items => _items
      .where((event) =>
          (owner == true || event.status != 'DRAFT') &&
          (owner == true || event.startTime != null))
      .toList(growable: false);

  String? placeName(EventDetail event) => _places[event.locationId]?.name;

  static const _phases = {'UPCOMING', 'ONGOING', 'PAST'};

  String? get _serverStatus => _phases.contains(status) ? 'PUBLISHED' : status;

  bool _matchesStatus(EventDetail event, DateTime now) {
    final filter = status;
    if (filter == null) return event.status != 'CANCELLED';
    if (_phases.contains(filter)) {
      return EventCalendar.phase(event, now) == filter;
    }
    return event.status == filter;
  }

  /// All matching days, independent of the selected day.
  List<EventDetail> get calendarItems {
    final now = EventCalendar.vietnamNow();
    return items
        .where((event) => _matches(event) && _matchesStatus(event, now))
        .toList(growable: false);
  }

  List<EventDetail> eventsOn(DateTime day) => calendarItems
      .where((event) => EventCalendar.covers(event, day))
      .toList(growable: false);

  bool _matches(EventDetail event) {
    final needle = VietnameseSearch.fold(query);
    if (needle.isEmpty) return true;
    final place = _places[event.locationId];
    return VietnameseSearch.fold([event.name, place?.name, place?.address]
            .whereType<String>()
            .join(' '))
        .contains(needle);
  }

  List<EventDetail> get visible {
    final source = upcomingOnly ? _upcoming : calendarItems;
    return source
        .where((event) =>
            _matches(event) &&
            (upcomingOnly ||
                selectedDay == null ||
                EventCalendar.covers(event, selectedDay!)))
        .toList(growable: false);
  }

  void search(String value) {
    query = value;
    changed();
  }

  Future<void> _probeOwner() async {
    if (_checkingOwner || !active) return;
    _checkingOwner = true;
    owner = null;
    ownerError = null;
    changed();
    try {
      final allowed = await repository.isOwner(clanId);
      if (!active) return;
      owner = allowed;
    } catch (cause) {
      if (active) ownerError = displayError(cause);
    } finally {
      if (active) {
        if (owner != true) {
          if (status == 'DRAFT') status = null;
          if (unscheduledOnly) {
            unscheduledOnly = false;
            _items = const [];
          }
        }
        _checkingOwner = false;
        changed();
      }
    }
  }

  Future<void> _loadPlaces() async {
    _places = const {};
    placeError = null;
    final found = <int, EventPlace>{};
    try {
      for (var page = 0; page < 100 && active; page++) {
        final result = await repository.places(clanId, page);
        if (!active) return;
        for (final place in result.items) {
          if (place.clanId == clanId) found[place.id] = place;
        }
        if (result.last) break;
        if (page == 99) placeError = AppStrings.placeSearchUnavailable;
      }
      if (active) _places = Map.unmodifiable(found);
    } catch (cause) {
      if (active) placeError = displayError(cause);
    } finally {
      changed();
    }
  }

  Future<void> open() async {
    if (busy || !active || _opening) return;
    _opening = true;
    final wasUnscheduled = unscheduledOnly;
    final wasDraft = status == 'DRAFT';
    // Reads begin without waiting for the owner probe.
    final ownership = _probeOwner();
    final places = _loadPlaces();
    await run(_load);
    await Future.wait([ownership, places]);
    if (active && owner != true && (wasUnscheduled || wasDraft)) {
      await run(_load);
    }
    _opening = false;
    overviewRevision++;
    changed();
  }

  Future<void> _load() async {
    if (!active) return;
    final loadUpcoming = upcomingOnly;
    final loadUnscheduled = unscheduledOnly;
    _items = const [];
    _upcoming = const [];
    changed();
    final found = <int, EventDetail>{};
    final now = EventCalendar.vietnamNow();
    final until = now.add(const Duration(days: 400));
    for (var page = 0; page < 100; page++) {
      final result = loadUpcoming
          ? await repository.month(
              clanId, page, EventCalendar.wire(now), EventCalendar.wire(until),
              type: type, status: 'PUBLISHED')
          : loadUnscheduled
              ? await repository.allEvents(clanId, page,
                  type: type, status: _serverStatus)
              : await repository.month(clanId, page, EventCalendar.from(month),
                  EventCalendar.to(month),
                  type: type, status: _serverStatus);
      if (!active) return;
      for (final event in result.items) {
        if (event.clanId != clanId) continue;
        if (loadUpcoming) {
          if (EventCalendar.phase(event, now) == 'UPCOMING') {
            found[event.id] = event;
          }
        } else if (!loadUnscheduled || event.startTime == null) {
          found[event.id] = event;
        }
      }
      if (result.last) break;
      if (page == 99) error = AppStrings.monthLimit;
    }
    if (loadUnscheduled && !unscheduledOnly) return;
    if (loadUpcoming) {
      _upcoming = found.values.toList()
        ..sort((a, b) => (a.startTime ?? '').compareTo(b.startTime ?? ''));
    } else {
      _items = List.unmodifiable(found.values);
    }
  }

  Future<void> move(int delta) async {
    if (busy || _opening) return;
    final next = EventCalendar.shift(month, delta);
    if (next.year < 1900 || next.year > 2098) return;
    month = next;
    selectedDay = null;
    await run(_load);
  }

  Future<void> today() async {
    if (busy || _opening) return;
    month = EventCalendar.month(EventCalendar.vietnamNow());
    selectedDay = null;
    await run(_load);
  }

  Future<void> filters({String? nextType, String? nextStatus}) async {
    if (!active || controlsBusy) return;
    final allowedStatus =
        nextStatus == 'DRAFT' && owner != true ? null : nextStatus;
    final effectiveStatus = upcomingOnly ? status : allowedStatus;
    if (type == nextType && status == effectiveStatus) return;
    type = nextType;
    status = effectiveStatus;
    await run(_load);
  }

  void selectDay(DateTime? day) {
    selectedDay = day;
    changed();
  }

  Future<void> showUnscheduled() async {
    if (busy || _opening || owner != true) return;
    unscheduledOnly = !unscheduledOnly;
    upcomingOnly = false;
    selectedDay = null;
    await run(_load);
  }

  Future<void> showUpcoming() async {
    if (busy || _opening) return;
    upcomingOnly = !upcomingOnly;
    unscheduledOnly = false;
    await run(_load);
  }

  Future<void> showMonth({required bool asCalendar}) async {
    if (!active || controlsBusy) return;
    final reload = upcomingOnly || unscheduledOnly;
    upcomingOnly = false;
    unscheduledOnly = false;
    calendar = asCalendar;
    if (reload) {
      await run(_load);
    } else {
      changed();
    }
  }

  void toggleCalendar() {
    calendar = !calendar;
    changed();
  }
}
