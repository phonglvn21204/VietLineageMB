import '../../domain/failure.dart';
import '../../domain/models/refund_receipt.dart';
import '../../shared_ui/constants/app_strings.dart';
import 'json_reader.dart';

RefundReceiptState _state(Object? value) {
  for (final state in RefundReceiptState.values) {
    if (state.code == value) return state;
  }
  throw const AppFailure(AppStrings.invalidResponse);
}

RefundReceipt decodeRefundReceipt(
    Object? raw, int requestId, int transferId) {
  final json = jsonObject(raw);
  final version = requiredField<int>(json, 'version');
  final source = requiredField<String>(json, 'source');
  if (positiveId(json, 'transferEntryId') != transferId ||
      positiveId(json, 'refundRequestId') != requestId ||
      version < 0 ||
      !const {'MANUAL', 'SEPAY_SANDBOX'}.contains(source)) {
    throw const AppFailure(AppStrings.scopeMismatch);
  }
  return RefundReceipt(
    transferId: transferId,
    requestId: requestId,
    amount: positiveId(json, 'amount'),
    version: version,
    source: source,
    state: _state(json['state']),
    allowed: List.unmodifiable(
        requiredField<List<dynamic>>(json, 'allowedStates').map(_state)),
    history: List.unmodifiable(
        requiredField<List<dynamic>>(json, 'history').map((raw) {
      final event = jsonObject(raw);
      return RefundReceiptEvent(
        id: positiveId(event, 'id'),
        actorId: positiveId(event, 'actorId'),
        state: _state(event['state']),
        recordedAt: requiredField<String>(event, 'recordedAt'),
        reason: optionalText(event, 'reason'),
        proofId: event['proofId'] == null ? null : positiveId(event, 'proofId'),
      );
    })),
  );
}
