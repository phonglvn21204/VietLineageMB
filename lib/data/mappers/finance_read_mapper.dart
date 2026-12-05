import '../../domain/failure.dart';
import '../../domain/models/finance_read.dart';
import '../../shared_ui/constants/app_strings.dart';
import 'event_finance_mapper.dart';
import 'json_reader.dart';

int? _id(Map<String, dynamic> j, String key) =>
    j[key] == null ? null : positiveId(j, key);

int _amount(Map<String, dynamic> j, String key) {
  final value = requiredField<int>(j, key);
  if (value < 0) throw const AppFailure(AppStrings.invalidResponse);
  return value;
}

int? _optionalAmount(Map<String, dynamic> j, String key) =>
    j[key] == null ? null : _amount(j, key);

List<int> _proofs(Map<String, dynamic> j) {
  final result = <int>[];
  for (final id in requiredField<List<dynamic>>(j, 'proofIds')) {
    if (id is! int || id < 1) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    result.add(id);
  }
  return List.unmodifiable(result);
}

FinanceRecordDetail decodeFinanceRecord(Map<String, dynamic> j,
    {required bool cash}) {
  if (cash) {
    return FinanceRecordDetail(
        cash: decodeFinanceCash(j),
        collector: optionalText(j, 'collectedByName'),
        recorder: optionalText(j, 'recordedByName'),
        confirmedBy: _id(j, 'confirmedById'),
        confirmedAt: optionalText(j, 'confirmedAt'),
        note: optionalText(j, 'note'),
        reason: optionalText(j, 'decisionReason'),
        proofIds: _proofs(j));
  }
  return FinanceRecordDetail(
      expense: decodeFinanceExpense(j),
      createdBy: _id(j, 'createdById'),
      approvedBy: _id(j, 'approvedById'),
      paidBy: _id(j, 'paidById'),
      approvedAt: optionalText(j, 'approvedAt'),
      paidAt: optionalText(j, 'paidAt'),
      reference: optionalText(j, 'paymentReference'),
      reason: optionalText(j, 'decisionReason'),
      proofIds: _proofs(j));
}

FinanceBookRow decodeFinanceBook(
    Map<String, dynamic> j, FinanceBookKind kind, int planId) {
  final id = positiveId(j, 'id');
  switch (kind) {
    case FinanceBookKind.contributions:
      final type = requiredField<String>(j, 'resourceType');
      if (!const {'BANK_DONATION', 'CASH_CONTRIBUTION'}.contains(type)) {
        throw const AppFailure(AppStrings.invalidResponse);
      }
      return FinanceBookRow(
          id: id,
          kind: type,
          state: requiredField<String>(j, 'state'),
          method: requiredField<String>(j, 'method'),
          actor: optionalText(j, 'donorName'),
          time: optionalText(j, 'recordedAt'),
          amount: _optionalAmount(j, 'declaredAmount'),
          confirmed: _optionalAmount(j, 'confirmedAmount'),
          refunded: _optionalAmount(j, 'refundedAmount'),
          cashId: type == 'CASH_CONTRIBUTION' ? id : null,
          donationId: type == 'BANK_DONATION' ? id : null);
    case FinanceBookKind.entries:
      if (positiveId(j, 'planId') != planId) {
        throw const AppFailure(AppStrings.scopeMismatch);
      }
      return FinanceBookRow(
          id: id,
          kind: requiredField<String>(j, 'kind'),
          method: requiredField<String>(j, 'method'),
          actor: optionalText(j, 'actorName'),
          time: optionalText(j, 'occurredAt'),
          reason: optionalText(j, 'reason'),
          reference: optionalText(j, 'reference'),
          amount: _amount(j, 'amount'),
          cashId: _id(j, 'cashContributionId'),
          expenseId: _id(j, 'expenseId'),
          proofId: _id(j, 'proofId'));
    case FinanceBookKind.history:
      final result = jsonObject(j['result']);
      final type = requiredField<String>(result, 'resourceType');
      final resource = positiveId(result, 'resourceId');
      return FinanceBookRow(
          id: id,
          kind: requiredField<String>(j, 'operation'),
          state: requiredField<String>(result, 'state'),
          actor: optionalText(j, 'actorName'),
          time: optionalText(j, 'recordedAt'),
          reason: optionalText(j, 'reason'),
          resourceId: resource,
          resultVersion: _amount(result, 'resultVersion'),
          cashId: type == 'CASH_CONTRIBUTION' ? resource : null,
          expenseId: type == 'EXPENSE' ? resource : null);
  }
}
