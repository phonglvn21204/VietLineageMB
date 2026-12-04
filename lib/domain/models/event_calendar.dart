import 'event_detail.dart';

/// UTC is only a neutral calendar container. Wire values are Vietnam wall-clock strings.
abstract final class EventCalendar {
  static DateTime vietnamNow([DateTime? instant]) =>
      (instant ?? DateTime.now()).toUtc().add(const Duration(hours: 7));
  static DateTime month(DateTime date) => DateTime.utc(date.year, date.month);
  static DateTime shift(DateTime date, int delta) =>
      DateTime.utc(date.year, date.month + delta);
  static String _two(int n) => n.toString().padLeft(2, '0');
  static String dayKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${_two(date.month)}-${_two(date.day)}';
  static String wire(DateTime date) =>
      '${dayKey(date)}T${_two(date.hour)}:${_two(date.minute)}:${_two(date.second)}';
  static String from(DateTime date) => wire(month(date));
  static String to(DateTime date) => wire(shift(date, 1));
  static DateTime? parse(String? value) {
    if (value == null) return null;
    final match = RegExp(
            r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})(?::(\d{2})(?:\.(\d{1,9}))?)?$')
        .firstMatch(value);
    if (match == null) return null;
    final parts = [for (var i = 1; i <= 6; i++) int.parse(match[i] ?? '0')];
    // Legacy LocalDateTime reads can contain fractions; wire() uses whole seconds.
    final fraction = (match[7] ?? '').padRight(6, '0').substring(0, 6);
    final microseconds = int.parse(fraction);
    final date = DateTime.utc(parts[0], parts[1], parts[2], parts[3], parts[4],
        parts[5], microseconds ~/ 1000, microseconds % 1000);
    if (parts[0] < 1 ||
        date.year != parts[0] ||
        date.month != parts[1] ||
        date.day != parts[2] ||
        date.hour != parts[3] ||
        date.minute != parts[4] ||
        date.second != parts[5]) {
      return null;
    }
    return date;
  }

  static String phase(EventDetail event, [DateTime? now]) {
    if (event.status == 'CANCELLED' || event.status == 'DRAFT') {
      return event.status;
    }
    final start = parse(event.startTime);
    if (start == null) return 'UNSCHEDULED';
    final clock = now ?? vietnamNow();
    if (start.isAfter(clock)) return 'UPCOMING';
    final end = parse(event.endTime) ??
        DateTime.utc(start.year, start.month, start.day + 1);
    return end.isAfter(clock) ? 'ONGOING' : 'PAST';
  }

  static bool covers(EventDetail event, DateTime day) {
    final start = parse(event.startTime);
    if (start == null) return false;
    final midnight = DateTime.utc(day.year, day.month, day.day);
    final next = midnight.add(const Duration(days: 1));
    final end = parse(event.endTime);
    return start.isBefore(next) &&
        (end == null ? !start.isBefore(midnight) : end.isAfter(midnight));
  }
}
