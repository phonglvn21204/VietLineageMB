import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/domain/utils/vietnam_time.dart';
import 'package:vietlineage_mobile/shared_ui/utils/date_formatter.dart';

void main() {
  test('UTC audit and Vietnam wall-clock show the same instant', () {
    expect(DateFormatter.auditTime('2026-12-08T05:30:00'),
        '08/12/2026 · 12:30');
    expect(DateFormatter.eventTime('2026-12-08T12:30:00'),
        '08/12/2026 · 12:30');
    expect(DateFormatter.auditTime('2026-12-08T12:30:00+07:00'),
        '08/12/2026 · 12:30');
    expect(DateFormatter.eventTime('2026-12-08T05:30:00Z'),
        '08/12/2026 · 12:30');
  });

  test('midnight rollover and deadline use explicit source clocks', () {
    expect(DateFormatter.auditDay('2026-12-31T20:00:00'),
        '01/01/2027');
    expect(VietnamTime.parse('2026-12-08T12:30:00', ServerClock.vietnam),
        DateTime.utc(2026, 12, 8, 5, 30));
    expect(VietnamTime.parse('2026-12-08T05:30:00Z', ServerClock.vietnam),
        DateTime.utc(2026, 12, 8, 5, 30));
  });

  test('invalid dates and offsets cannot silently roll over', () {
    expect(DateFormatter.auditTime('2026-02-30T12:00:00'), isNull);
    expect(DateFormatter.eventTime('2026-12-08T24:00:00'), isNull);
    expect(VietnamTime.parse('2026-12-08T12:00:00+07:99', ServerClock.utc),
        isNull);
  });
}
