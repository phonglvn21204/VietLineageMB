import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/data/mappers/finance_read_mapper.dart';
import 'package:vietlineage_mobile/data/mappers/event_finance_mapper.dart';
import 'package:vietlineage_mobile/domain/models/finance_read.dart';

void main() {
  test('cash detail reads saved proof IDs and action uses actual state', () {
    final record = decodeFinanceRecord({
      'id': 4,
      'planId': 7,
      'version': 2,
      'donorId': 9,
      'receiptNumber': 'R1',
      'state': 'CONFIRMED',
      'amount': 100,
      'refundedAmount': 0,
      'receivedAt': '2026-12-05T08:00:00',
      'proofIds': [3],
    }, cash: true);
    expect(record.id, 4);
    expect(record.proofIds, [3]);
    expect(record.actions('CLOSED'), ['REFUND']);
    expect(record.actions('SETTLED'), isEmpty);
  });

  test('budget results are authoritative and remaining budget may be signed',
      () {
    final row = decodeFinanceBudgetResult({
      'id': 1,
      'name': 'Food',
      'workState': 'DONE',
      'plannedAmount': 100,
      'actualExpense': 150,
      'reservedExpense': 10,
      'remainingBudget': -60,
    });
    expect(row.actualExpense, 150);
    expect(row.remainingBudget, -60);
  });

  test('ledger entries cannot belong to another plan', () {
    expect(
        () => decodeFinanceBook(
            {'id': 4, 'planId': 9}, FinanceBookKind.entries, 7),
        throwsException);
  });
}
