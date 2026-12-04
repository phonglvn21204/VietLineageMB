/// Backend event timestamps are Vietnam wall-clock local datetimes.
/// Preserve the date/time as returned, rather than converting device timezone.
abstract final class DateFormatter {
  static String? eventTime(String? value) {
    if (value == null) return null;
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})').firstMatch(value);
    if (match == null) return null;
    return '${match[3]}/${match[2]}/${match[1]} · ${match[4]}:${match[5]}';
  }
}
