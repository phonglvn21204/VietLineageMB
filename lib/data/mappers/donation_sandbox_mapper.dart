import '../../domain/failure.dart';
import '../../domain/models/donation_sandbox.dart';
import '../../shared_ui/constants/app_strings.dart';
import 'json_reader.dart';

bool sandboxHubEnabled(Map<String, dynamic> j) =>
    j['enabled'] == true && j['environment'] == 'SANDBOX';

SandboxAttempt decodeSandboxPayment(Map<String, dynamic> j) => SandboxAttempt(
    id: positiveId(j, 'id'),
    status: requiredField<String>(j, 'status'),
    amount: positiveId(j, 'amount'),
    issuedAt: optionalText(j, 'issuedAt'));

SandboxState decodeSandboxPaymentState(Map<String, dynamic> j) {
  if (!sandboxHubEnabled(j)) {
    return const SandboxState(enabled: false, attempts: []);
  }
  final raw = j['attempt'];
  return SandboxState(
      enabled: true,
      attempts:
          raw == null ? const [] : [decodeSandboxPayment(jsonObject(raw))]);
}

SandboxAttempt decodeSandboxRefund(Map<String, dynamic> j, int requestId) {
  if (j['environment'] != 'SANDBOX' ||
      positiveId(j, 'refundRequestId') != requestId) {
    throw const AppFailure(AppStrings.scopeMismatch);
  }
  return SandboxAttempt(
      id: positiveId(j, 'id'),
      status: requiredField<String>(j, 'status'),
      amount: positiveId(j, 'amount'),
      reference: requiredField<String>(j, 'transferCode'));
}
