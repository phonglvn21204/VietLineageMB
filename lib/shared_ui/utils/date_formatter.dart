import '../../domain/utils/vietnam_time.dart';

abstract final class DateFormatter {
  /// Event schedules and bank occurrence timestamps are Vietnam wall-clock.
  static String? eventTime(String? value) =>
      VietnamTime.format(value, ServerClock.vietnam);

  /// System audit and recorded receipt timestamps are UTC.
  static String? auditTime(String? value) =>
      VietnamTime.format(value, ServerClock.utc);

  static String? auditDay(String? value) =>
      VietnamTime.format(value, ServerClock.utc, dateOnly: true);

  static DateTime? auditInstant(String? value) =>
      VietnamTime.parse(value, ServerClock.utc);

  static String instantTime(DateTime value) => VietnamTime.formatInstant(value);
}
