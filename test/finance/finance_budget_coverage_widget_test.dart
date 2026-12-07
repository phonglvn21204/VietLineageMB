import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/domain/models/event_finance.dart';
import 'package:vietlineage_mobile/presentation/finance/widgets/finance_report_overview.dart';

void main() {
  testWidgets('budget coverage includes refunds and allocations',
      (tester) async {
    const bank = FinanceTotals(
        received: 100,
        refunded: 20,
        refundReserved: 0,
        spent: 0,
        returned: 0,
        expenseReserved: 0,
        allocationIn: 10,
        allocationOut: 5,
        balance: 85,
        available: 85);
    const cash = FinanceTotals(
        received: 0,
        refunded: 0,
        refundReserved: 0,
        spent: 0,
        returned: 0,
        expenseReserved: 0,
        allocationIn: 0,
        allocationOut: 0,
        balance: 0,
        available: 0);
    const report = FinanceReport(
        planId: 1,
        eventId: 1,
        environment: 'SANDBOX',
        state: 'FUNDRAISING',
        budgetRevision: 1,
        budgetTotal: 100,
        bank: bank,
        cash: cash,
        totalReceived: 100,
        totalRefunded: 20,
        totalSpent: 0,
        totalReturned: 0,
        balance: 85,
        available: 85,
        reportedAt: '',
        basis: '');
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: FinanceBudgetCoverageCard(report: report))));
    expect(find.textContaining('Thiếu 15'), findsOneWidget);
    final progress = tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(progress.value, closeTo(0.85, 0.001));
  });
}
