import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/domain/models/finance_management.dart';
import 'package:vietlineage_mobile/domain/models/event_finance.dart';

void main() {
  test('budget validation bounds quantities, total and environment', () {
    const row = BudgetDraft('Meals', 3, 150000);
    expect(row.total, 450000);
    expect(const FinancePlanDraft('Event', 'Meals', 'SANDBOX', [row]).valid,
        isTrue);
    expect(const FinancePlanDraft('Event', 'Meals', 'UNKNOWN', [row]).valid,
        isFalse);
    expect(const BudgetDraft('Overflow', 1000000, 999999999999).valid, isFalse);
    expect(
        const FinancePlanDraft(
            'Event', 'Meals', 'LIVE', [BudgetDraft('Free', 1, 0)]).valid,
        isFalse);
  });
  test('budget progress uses the item version, not the plan version', () {
    const item = FinanceBudgetItem(
        id: 7,
        version: 3,
        name: 'Meals',
        quantity: 2,
        unitCost: 100,
        plannedAmount: 200,
        workState: 'TODO');
    final command = FinanceCommand.progress(item, 'DONE');
    expect(command.path, '/plan/items/7/progress');
    expect(command.method, 'PATCH');
    expect(command.body, {'expectedVersion': 3, 'workState': 'DONE'});
    expect(command.resourceType, 'BUDGET_ITEM');
  });
  test('action carries version and proof only when supplied', () {
    final action = FinanceCommand.action(
        '/expenses/8', 'EXPENSE', 8, 4, 'RECORD_PAYMENT', 'Paid',
        proofId: 3, reference: 'R1', occurredAt: '2026-12-04T12:00:00');
    expect(action.path, '/expenses/8/actions');
    expect(action.body['expectedVersion'], 4);
    expect(action.body['proofId'], 3);
    expect(action.body.containsKey('amount'), isFalse);
  });
}
