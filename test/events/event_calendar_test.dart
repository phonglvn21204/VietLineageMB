import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/domain/models/clan_event.dart';
import 'package:vietlineage_mobile/domain/models/event_calendar.dart';
import 'package:vietlineage_mobile/domain/models/event_detail.dart';

EventDetail event(String? start, String? end) => EventDetail(
    summary: ClanEvent(
        id: 1, clanId: 2, name: 'Test', status: 'PUBLISHED', startTime: start),
    version: 0,
    type: 'OTHER',
    endTime: end);

void main() {
  test('legacy fractional seconds are read, not sent in writes', () {
    final value = EventCalendar.parse('2026-11-15T09:00:00.123456');
    expect(value, DateTime.utc(2026, 11, 15, 9, 0, 0, 123, 456));
    expect(EventCalendar.wire(value!), '2026-11-15T09:00:00');
    expect(EventCalendar.parse('2026-11-15T09:00:00.123456789Z'), isNull);
    expect(
        EventCalendar.covers(
            event('2026-12-01T08:00:00.123456', '2026-12-03T00:00:00.000000'),
            DateTime.utc(2026, 12, 3)),
        isFalse);
  });
  test('Vietnam clock rolls into next day without timezone suffix', () {
    final date = EventCalendar.vietnamNow(DateTime.utc(2026, 12, 31, 18));
    expect(EventCalendar.wire(date), '2027-01-01T01:00:00');
    expect(EventCalendar.from(date), '2027-01-01T00:00:00');
    expect(EventCalendar.to(date), '2027-02-01T00:00:00');
  });
  test('multi-day event ending at midnight does not spill into next day', () {
    final value = event('2026-12-01T08:00:00', '2026-12-03T00:00:00');
    expect(EventCalendar.covers(value, DateTime.utc(2026, 12, 1)), isTrue);
    expect(EventCalendar.covers(value, DateTime.utc(2026, 12, 2)), isTrue);
    expect(EventCalendar.covers(value, DateTime.utc(2026, 12, 3)), isFalse);
    expect(EventCalendar.covers(event(null, null), DateTime.utc(2026, 12, 1)),
        isFalse);
  });
  test('strict wall clock rejects rollover and offset', () {
    expect(EventCalendar.parse('2026-02-30T08:00:00'), isNull);
    expect(EventCalendar.parse('2026-12-01T25:00:00'), isNull);
    expect(EventCalendar.parse('2026-12-01T08:00:00Z'), isNull);
  });
}
