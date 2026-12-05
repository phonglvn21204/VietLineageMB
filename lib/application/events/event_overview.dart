import '../../domain/failure.dart';
import '../../domain/models/event_detail.dart';
import '../../domain/models/page_data.dart';
import '../../domain/repositories/event_feature_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import 'event_calendar.dart';

enum EventOverviewKind { upcoming, memorial, month, draft, past }

Future<List<EventDetail>> loadEventOverview(EventFeatureRepository repository,
    int clanId, DateTime month, EventOverviewKind kind,
    {required bool owner, DateTime? clock}) async {
  final now = clock ?? EventCalendar.vietnamNow();
  final lastDay = DateTime.utc(now.year + 1, now.month + 1, 0).day;
  final nextYear = DateTime.utc(now.year + 1, now.month,
      now.day > lastDay ? lastDay : now.day, now.hour, now.minute, now.second);
  final until = now.add(const Duration(days: 400));
  Future<PageData<EventDetail>> read(int page) => switch (kind) {
        EventOverviewKind.upcoming => repository.month(
            clanId, page, EventCalendar.wire(now), EventCalendar.wire(until),
            status: 'PUBLISHED'),
        EventOverviewKind.memorial => repository.month(
            clanId, page, EventCalendar.wire(now), EventCalendar.wire(nextYear),
            type: 'MEMORIAL', status: 'PUBLISHED'),
        EventOverviewKind.month => repository.month(
            clanId, page, EventCalendar.from(month), EventCalendar.to(month)),
        EventOverviewKind.draft =>
          repository.allEvents(clanId, page, status: 'DRAFT'),
        EventOverviewKind.past =>
          repository.allEvents(clanId, page, status: 'PUBLISHED'),
      };
  if (kind == EventOverviewKind.draft && !owner) {
    throw const AppFailure(AppStrings.forbidden);
  }
  final found = <int, EventDetail>{};
  for (var page = 0; page < 100; page++) {
    final result = await read(page);
    for (final e in result.items) {
      if (e.clanId != clanId) throw const AppFailure(AppStrings.scopeMismatch);
      final start = EventCalendar.parse(e.startTime);
      final accepted = switch (kind) {
        EventOverviewKind.upcoming => e.status == 'PUBLISHED' &&
            start != null &&
            start.isAfter(now) &&
            start.isBefore(until),
        EventOverviewKind.memorial => e.status == 'PUBLISHED' &&
            e.type == 'MEMORIAL' &&
            start != null &&
            !start.isBefore(now) &&
            start.isBefore(nextYear),
        EventOverviewKind.month => e.status != 'CANCELLED' &&
            (owner || e.status == 'PUBLISHED') &&
            start != null,
        EventOverviewKind.draft => e.status == 'DRAFT',
        EventOverviewKind.past =>
          e.status == 'PUBLISHED' && EventCalendar.phase(e, now) == 'PAST',
      };
      if (accepted) found[e.id] = e;
    }
    if (result.last) {
      final items = found.values.toList()
        ..sort((a, b) => (a.startTime ?? '').compareTo(b.startTime ?? ''));
      return List.unmodifiable(
          kind == EventOverviewKind.past ? items.reversed : items);
    }
  }
  throw const AppFailure(AppStrings.monthLimit);
}
