import 'event_finance.dart';

class FinanceRecordDetail {
  const FinanceRecordDetail(
      {this.cash,
      this.expense,
      this.collector,
      this.recorder,
      this.note,
      this.reason,
      this.confirmedAt,
      this.approvedAt,
      this.paidAt,
      this.reference,
      this.confirmedBy,
      this.createdBy,
      this.approvedBy,
      this.paidBy,
      required this.proofIds})
      : assert((cash == null) != (expense == null));
  final FinanceCashReceipt? cash;
  final FinanceExpense? expense;
  final String? collector,
      recorder,
      note,
      reason,
      confirmedAt,
      approvedAt,
      paidAt,
      reference;
  final int? confirmedBy, createdBy, approvedBy, paidBy;
  final List<int> proofIds;
  int get id => cash?.id ?? expense!.id;
  int get planId => cash?.planId ?? expense!.planId;
  int get version => cash?.version ?? expense!.version;
  String get state => cash?.state ?? expense!.state;
  bool get isCash => cash != null;

  List<String> actions(String planState) {
    if (planState == 'SETTLED') return const [];
    if (isCash) {
      if (state == 'PENDING') {
        return [
          if (const {'FUNDRAISING', 'CLOSED'}.contains(planState)) 'CONFIRM',
          'REJECT'
        ];
      }
      return state == 'CONFIRMED' && cash!.amount > cash!.refundedAmount
          ? const ['REFUND']
          : const [];
    }
    return switch (state) {
      'DRAFT' => const ['EDIT', 'SUBMIT', 'CANCEL'],
      'REJECTED' => const ['EDIT', 'CANCEL'],
      'SUBMITTED' => const ['APPROVE', 'REJECT', 'CANCEL'],
      'APPROVED' => const ['CANCEL', 'RECORD_PAYMENT'],
      'PAID' => expense!.amount > expense!.returnedAmount
          ? const ['RECORD_RETURN']
          : const [],
      _ => const [],
    };
  }
}

enum FinanceBookKind { contributions, entries, history }

class FinanceBookRow {
  const FinanceBookRow(
      {required this.id,
      required this.kind,
      this.state,
      this.method,
      this.actor,
      this.reason,
      this.reference,
      this.time,
      this.amount,
      this.confirmed,
      this.refunded,
      this.cashId,
      this.expenseId,
      this.donationId,
      this.proofId,
      this.resourceId,
      this.resultVersion});
  final int id;
  final String kind;
  final String? state, method, actor, reason, reference, time;
  final int? amount,
      confirmed,
      refunded,
      cashId,
      expenseId,
      donationId,
      proofId,
      resourceId,
      resultVersion;
}
