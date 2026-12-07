import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/data/mappers/refund_receipt_mapper.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/refund_receipt.dart';

void main() {
  Map<String, dynamic> body() => {
        'transferEntryId': 12,
        'refundRequestId': 9,
        'amount': 10000,
        'source': 'SEPAY_SANDBOX',
        'version': 0,
        'state': 'AWAITING_CONFIRMATION',
        'allowedStates': ['RECEIVED', 'NOT_RECEIVED'],
        'history': [],
      };

  test('maps authoritative transfer and allowed states', () {
    final value = decodeRefundReceipt(body(), 9, 12);
    expect(value.sandbox, isTrue);
    expect(value.state, RefundReceiptState.awaitingConfirmation);
    expect(value.allowed, contains(RefundReceiptState.received));
  });

  test('rejects wrong transfer or request', () {
    expect(
        () => decodeRefundReceipt(body(), 9, 13), throwsA(isA<AppFailure>()));
    expect(
        () => decodeRefundReceipt(body(), 8, 12), throwsA(isA<AppFailure>()));
  });
}
