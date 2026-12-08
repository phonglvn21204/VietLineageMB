/// API timestamps without an offset must be interpreted by their field contract.
enum ServerClock { utc, vietnam }

abstract final class VietnamTime {
  static const _offset = Duration(hours: 7);
  static final _timestamp = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})(?::(\d{2})(?:\.\d{1,9})?)?(Z|[+-]\d{2}:?\d{2})?$');

  /// Returns an absolute instant; never consults the phone's time zone.
  static DateTime? parse(String? value, ServerClock source) {
    if (value == null) return null;
    final match = _timestamp.firstMatch(value);
    if (match == null) return null;
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final hour = int.parse(match[4]!);
    final minute = int.parse(match[5]!);
    final second = int.parse(match[6] ?? '0');
    if (year < 1 ||
        month < 1 ||
        month > 12 ||
        day < 1 ||
        day > DateTime.utc(year, month + 1, 0).day ||
        hour > 23 ||
        minute > 59 ||
        second > 59) {
      return null;
    }
    final offset = match[7];
    if (offset != null && offset != 'Z') {
      final digits = offset.substring(1).replaceAll(':', '');
      if (int.parse(digits.substring(0, 2)) > 23 ||
          int.parse(digits.substring(2)) > 59) {
        return null;
      }
    }
    return DateTime.tryParse(
            offset != null
                ? value
                : '$value${source == ServerClock.utc ? 'Z' : '+07:00'}')
        ?.toUtc();
  }

  static String _two(int value) => value.toString().padLeft(2, '0');

  /// Shift only for formatting; never return this wall-clock value as an instant.
  static String formatInstant(DateTime instant, {bool dateOnly = false}) {
    final local = instant.toUtc().add(_offset);
    final date = '${_two(local.day)}/${_two(local.month)}/${local.year}';
    return dateOnly
        ? date
        : '$date · ${_two(local.hour)}:${_two(local.minute)}';
  }

  static String? format(String? value, ServerClock source,
      {bool dateOnly = false}) {
    final instant = parse(value, source);
    return instant == null ? null : formatInstant(instant, dateOnly: dateOnly);
  }
}
