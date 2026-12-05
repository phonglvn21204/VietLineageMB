import '../models/donation.dart';
import '../models/donation_operation.dart';
import '../models/donation_sandbox.dart';

abstract interface class DonationSandboxRepository {
  Future<bool> sandboxAvailable(Donation donation);
  Future<SandboxState> sandboxPayment(Donation donation);
  Future<SandboxState> sandboxRefunds(Donation donation, RefundRequest request);
  Future<List<SandboxAttempt>> refundAttempts(
      Donation donation, RefundRequest request);
  Future<void> simulatePayment(Donation donation, String sender);
  Future<void> simulateRefund(
      Donation donation, RefundRequest request, int amount);
}
