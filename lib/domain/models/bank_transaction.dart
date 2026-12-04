class BankTransaction {
  const BankTransaction(
      {required this.id,
      required this.version,
      required this.status,
      required this.transactionId,
      required this.direction,
      required this.amount,
      this.reason,
      this.content,
      this.occurredAt,
      this.donationId,
      this.reviewReason});
  final int id, version, amount;
  final String status, transactionId, direction;
  final String? reason, content, occurredAt, reviewReason;
  final int? donationId;
  bool get canReview => status == 'REVIEW_REQUIRED';
  bool get canMatch => canReview && direction == 'credit';
}
