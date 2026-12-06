import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/domain/models/finance_management.dart';
import 'package:vietlineage_mobile/domain/models/event_finance.dart';

void main() {
  test('budget revision preserves IDs and sends additions separately', () {
    const item = FinanceBudgetItem(
        id: 12,
        version: 2,
        name: 'Meals',
        quantity: 2,
        unitCost: 50000,
        plannedAmount: 100000,
        workState: 'TODO');
    const plan = FinancePlan(
        id: 4,
        clanId: 1,
        eventId: 2,
        version: 7,
        budgetRevision: 2,
        name: 'Event',
        purpose: 'Meals',
        environment: 'SANDBOX',
        state: 'APPROVED',
        budgetTotal: 100000,
        items: [item]);
    const draft = FinancePlanDraft('Event', 'Meals', 'SANDBOX', [
      BudgetDraft('Meals', 3, 50000),
      BudgetDraft('Water', 1, 10000),
    ]);
    final revision = FinanceCommand.reviseBudget(plan, draft, ' reason ');
    expect(revision.path, '/plan/budget');
    expect(revision.method, 'PATCH');
    expect(revision.id, 4);
    expect(revision.body, {
      'expectedVersion': 7,
      'reason': 'reason',
      'items': [
        {'id': 12, 'quantity': 3, 'unitCost': 50000}
      ],
      'newItems': [
        {'name': 'Water', 'quantity': 1, 'unitCost': 10000}
      ],
    });
    final clear = FinanceCommand.collectionDeadline(plan, null, 'reason');
    expect(clear.path, '/plan/collection-deadline');
    expect(clear.body,
        {'expectedVersion': 7, 'reason': 'reason', 'closesAt': null});
  });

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
