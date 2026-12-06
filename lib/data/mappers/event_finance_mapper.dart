import '../../domain/failure.dart';
import '../../domain/models/event_finance.dart';
import '../../shared_ui/constants/app_strings.dart';
import 'json_reader.dart';

int _integer(Map<String, dynamic> j, String key, {bool signed = false}) {
  final value = requiredField<int>(j, key);
  if (!signed && value < 0) throw const AppFailure(AppStrings.invalidResponse);
  return value;
}

String _choice(Map<String, dynamic> j, String key, Set<String> choices) {
  final value = requiredField<String>(j, key);
  if (!choices.contains(value)) {
    throw const AppFailure(AppStrings.invalidResponse);
  }
  return value;
}

const _states = {'DRAFT', 'APPROVED', 'FUNDRAISING', 'CLOSED', 'SETTLED'};
const _environments = {'SANDBOX', 'LIVE'};

FinanceBudgetItem _item(Map<String, dynamic> j) => FinanceBudgetItem(
    id: positiveId(j, 'id'),
    version: _integer(j, 'version'),
    name: requiredField<String>(j, 'name'),
    quantity: positiveId(j, 'quantity'),
    unitCost: _integer(j, 'unitCost'),
    plannedAmount: _integer(j, 'plannedAmount'),
    workState: _choice(j, 'workState', {'TODO', 'IN_PROGRESS', 'DONE'}),
    assigneeName: optionalText(j, 'assigneeName'),
    description: optionalText(j, 'description'),
    assigneeId: j['assigneeId'] == null ? null : positiveId(j, 'assigneeId'));

FinancePlan decodeFinancePlan(Map<String, dynamic> j) => FinancePlan(
    id: positiveId(j, 'id'),
    clanId: positiveId(j, 'clanId'),
    eventId: positiveId(j, 'eventId'),
    version: _integer(j, 'version'),
    budgetRevision: positiveId(j, 'budgetRevision'),
    name: requiredField<String>(j, 'name'),
    purpose: requiredField<String>(j, 'purpose'),
    environment: _choice(j, 'environment', _environments),
    state: _choice(j, 'state', _states),
    budgetTotal: _integer(j, 'budgetTotal'),
    approvedAt: optionalText(j, 'approvedAt'),
    settledAt: optionalText(j, 'settledAt'),
    collectionClosesAt: optionalText(j, 'collectionClosesAt'),
    items: List.unmodifiable(requiredField<List<dynamic>>(j, 'items')
        .map((i) => _item(jsonObject(i)))));

FinanceTotals _totals(Map<String, dynamic> j) => FinanceTotals(
    received: _integer(j, 'received'),
    refunded: _integer(j, 'refunded'),
    refundReserved: _integer(j, 'refundReserved'),
    spent: _integer(j, 'spent'),
    returned: _integer(j, 'returned'),
    expenseReserved: _integer(j, 'expenseReserved'),
    allocationIn: _integer(j, 'allocationIn'),
    allocationOut: _integer(j, 'allocationOut'),
    balance: _integer(j, 'balance', signed: true),
    available: _integer(j, 'available', signed: true));

FinanceReport decodeFinanceReport(Map<String, dynamic> j) => FinanceReport(
    planId: positiveId(j, 'planId'),
    eventId: positiveId(j, 'eventId'),
    environment: _choice(j, 'environment', _environments),
    state: _choice(j, 'state', _states),
    budgetRevision: positiveId(j, 'budgetRevision'),
    budgetTotal: _integer(j, 'budgetTotal'),
    bank: _totals(jsonObject(j['bank'])),
    cash: _totals(jsonObject(j['cash'])),
    totalReceived: _integer(j, 'totalReceived'),
    totalRefunded: _integer(j, 'totalRefunded'),
    totalSpent: _integer(j, 'totalSpent'),
    totalReturned: _integer(j, 'totalReturned'),
    balance: _integer(j, 'balance', signed: true),
    available: _integer(j, 'available', signed: true),
    reportedAt: requiredField<String>(j, 'reportedAt'),
    basis: requiredField<String>(j, 'basis'),
    budgetItems: j['budgetItems'] == null
        ? null
        : List.unmodifiable(requiredField<List<dynamic>>(j, 'budgetItems')
            .map((row) => decodeFinanceBudgetResult(jsonObject(row)))));

FinanceCashReceipt decodeFinanceCash(Map<String, dynamic> j) =>
    FinanceCashReceipt(
        id: positiveId(j, 'id'),
        planId: positiveId(j, 'planId'),
        version: _integer(j, 'version'),
        donorId: positiveId(j, 'donorId'),
        receiptNumber: requiredField<String>(j, 'receiptNumber'),
        state: _choice(j, 'state', {'PENDING', 'CONFIRMED', 'REJECTED'}),
        amount: _integer(j, 'amount'),
        refundedAmount: _integer(j, 'refundedAmount'),
        receivedAt: requiredField<String>(j, 'receivedAt'),
        donorName: optionalText(j, 'donorName'));

FinanceExpense decodeFinanceExpense(Map<String, dynamic> j) => FinanceExpense(
    id: positiveId(j, 'id'),
    planId: positiveId(j, 'planId'),
    version: _integer(j, 'version'),
    budgetItemId: positiveId(j, 'budgetItemId'),
    description: requiredField<String>(j, 'description'),
    method: _choice(j, 'method', {'CASH', 'BANK_TRANSFER'}),
    state: _choice(j, 'state',
        {'DRAFT', 'SUBMITTED', 'APPROVED', 'PAID', 'REJECTED', 'CANCELLED'}),
    amount: _integer(j, 'amount'),
    returnedAmount: _integer(j, 'returnedAmount'),
    payee: optionalText(j, 'payee'));

FinanceBudgetResult decodeFinanceBudgetResult(Map<String, dynamic> j) =>
    FinanceBudgetResult(
        id: positiveId(j, 'id'),
        name: requiredField<String>(j, 'name'),
        workState: _choice(j, 'workState', {'TODO', 'IN_PROGRESS', 'DONE'}),
        plannedAmount: _integer(j, 'plannedAmount'),
        actualExpense: _integer(j, 'actualExpense'),
        reservedExpense: _integer(j, 'reservedExpense'),
        remainingBudget: _integer(j, 'remainingBudget', signed: true));
