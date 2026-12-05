import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/data/mappers/donation_mapper.dart';

void main() {
  test('refund history is tied to a request and only recorded transfers', () {
    final entry = decodeDonationEntry({
      'id': 9,
      'kind': 'REFUND_TRANSFER',
      'resultVersion': 3,
      'refundRequestId': 7,
      'amount': 1000
    });
    expect(entry.completedRefundFor(7), isTrue);
    expect(entry.completedRefundFor(8), isFalse);
    final approval = decodeDonationEntry({
      'id': 10,
      'kind': 'APPROVE_REFUND',
      'resultVersion': 4,
      'refundRequestId': 7,
      'amount': 1000
    });
    expect(approval.completedRefundFor(7), isFalse);
  });
}
