class SandboxAttempt {
  const SandboxAttempt(
      {required this.id,
      required this.amount,
      required this.status,
      this.reference,
      this.issuedAt});
  final int id, amount;
  final String status;
  final String? reference, issuedAt;
}

class SandboxState {
  const SandboxState(
      {required this.enabled,
      required this.attempts,
      this.maxAmount,
      this.canStart = true});
  final bool enabled;
  final List<SandboxAttempt> attempts;
  final int? maxAmount;
  final bool canStart;
  bool get hasPending => attempts.any((item) => item.status != 'CONFIRMED');
  bool get refundReady => enabled && canStart && !hasPending;
  bool get paymentReady => enabled && canStart && attempts.isEmpty;
}
