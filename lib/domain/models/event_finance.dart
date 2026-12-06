class FinanceBudgetItem {
  const FinanceBudgetItem(
      {required this.id,
      required this.version,
      required this.name,
      required this.quantity,
      required this.unitCost,
      required this.plannedAmount,
      required this.workState,
      this.assigneeName,
      this.assigneeId,
      this.description});
  final int id, version, quantity, unitCost, plannedAmount;
  final String name, workState;
  final String? assigneeName, description;
  final int? assigneeId;
}

class FinancePlan {
  const FinancePlan(
      {required this.id,
      required this.clanId,
      required this.eventId,
      required this.version,
      required this.budgetRevision,
      required this.name,
      required this.purpose,
      required this.environment,
      required this.state,
      required this.budgetTotal,
      required this.items,
      this.approvedAt,
      this.settledAt,
      this.collectionClosesAt});
  final int id, clanId, eventId, version, budgetRevision, budgetTotal;
  final String name, purpose, environment, state;
  final List<FinanceBudgetItem> items;
  final String? approvedAt, settledAt, collectionClosesAt;
}

class FinanceTotals {
  const FinanceTotals(
      {required this.received,
      required this.refunded,
      required this.refundReserved,
      required this.spent,
      required this.returned,
      required this.expenseReserved,
      required this.allocationIn,
      required this.allocationOut,
      required this.balance,
      required this.available});
  final int received,
      refunded,
      refundReserved,
      spent,
      returned,
      expenseReserved,
      allocationIn,
      allocationOut,
      balance,
      available;
}

class FinanceReport {
  const FinanceReport(
      {required this.planId,
      required this.eventId,
      required this.environment,
      required this.state,
      required this.budgetRevision,
      required this.budgetTotal,
      required this.bank,
      required this.cash,
      required this.totalReceived,
      required this.totalRefunded,
      required this.totalSpent,
      required this.totalReturned,
      required this.balance,
      required this.available,
      required this.reportedAt,
      required this.basis,
      this.budgetItems});
  final int planId,
      eventId,
      budgetRevision,
      budgetTotal,
      totalReceived,
      totalRefunded,
      totalSpent,
      totalReturned,
      balance,
      available;
  final String environment, state, reportedAt, basis;
  final FinanceTotals bank, cash;
  final List<FinanceBudgetResult>? budgetItems;
}

class FinanceCashReceipt {
  const FinanceCashReceipt(
      {required this.id,
      required this.planId,
      required this.version,
      required this.donorId,
      required this.receiptNumber,
      required this.state,
      required this.amount,
      required this.refundedAmount,
      required this.receivedAt,
      this.donorName});
  final int id, planId, version, donorId, amount, refundedAmount;
  final String receiptNumber, state, receivedAt;
  final String? donorName;
}

class FinanceExpense {
  const FinanceExpense(
      {required this.id,
      required this.planId,
      required this.version,
      required this.budgetItemId,
      required this.description,
      required this.method,
      required this.state,
      required this.amount,
      required this.returnedAmount,
      this.payee});
  final int id, planId, version, budgetItemId, amount, returnedAmount;
  final String description, method, state;
  final String? payee;
}

class FinanceBudgetResult {
  const FinanceBudgetResult(
      {required this.id,
      required this.name,
      required this.workState,
      required this.plannedAmount,
      required this.actualExpense,
      required this.reservedExpense,
      required this.remainingBudget});
  final int id, plannedAmount, actualExpense, reservedExpense, remainingBudget;
  final String name, workState;
}
