enum RefundReceiptState {
  awaitingConfirmation('AWAITING_CONFIRMATION'),
  received('RECEIVED'),
  notReceived('NOT_RECEIVED'),
  underReview('UNDER_REVIEW'),
  awaitingReconfirmation('AWAITING_RECONFIRMATION');

  const RefundReceiptState(this.code);
  final String code;
}

class RefundReceiptEvent {
  const RefundReceiptEvent({
    required this.id,
    required this.actorId,
    required this.state,
    required this.recordedAt,
    this.reason,
    this.proofId,
  });

  final int id, actorId;
  final RefundReceiptState state;
  final String recordedAt;
  final String? reason;
  final int? proofId;
}

class RefundReceipt {
  const RefundReceipt({
    required this.transferId,
    required this.requestId,
    required this.amount,
    required this.version,
    required this.source,
    required this.state,
    required this.allowed,
    required this.history,
  });

  final int transferId, requestId, amount, version;
  final String source;
  final RefundReceiptState state;
  final List<RefundReceiptState> allowed;
  final List<RefundReceiptEvent> history;

  bool get sandbox => source == 'SEPAY_SANDBOX';
}
