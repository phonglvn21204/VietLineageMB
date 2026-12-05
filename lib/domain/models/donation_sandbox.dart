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
  const SandboxState({required this.enabled, required this.attempts});
  final bool enabled;
  final List<SandboxAttempt> attempts;
  bool get refundReady =>
      enabled && attempts.every((item) => item.status == 'CONFIRMED');
  bool get paymentReady => enabled && attempts.isEmpty;
}
