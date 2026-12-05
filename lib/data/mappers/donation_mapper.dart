import '../../domain/failure.dart';
import '../../domain/models/donation.dart';
import '../../domain/models/donation_configuration.dart';
import '../../shared_ui/constants/app_strings.dart';
import 'json_reader.dart';

Never _invalid() => throw const AppFailure(AppStrings.invalidResponse);
int _nonnegative(Map<String, dynamic> j, String key) {
  final value = requiredField<int>(j, key);
  if (value < 0) _invalid();
  return value;
}

int? _optionalInt(Map<String, dynamic> j, String key, {bool id = false}) {
  if (j[key] == null) return null;
  return id ? positiveId(j, key) : _nonnegative(j, key);
}

String? _enum(Map<String, dynamic> j, String key, Set<String> values,
    {bool nullable = false}) {
  final value = optionalText(j, key);
  if (value == null && nullable) return null;
  if (!values.contains(value)) _invalid();
  return value;
}

DonationCampaign decodeCampaign(Map<String, dynamic> j) {
  final currency = optionalText(j, 'currency');
  if (currency != null && currency != 'VND') _invalid();
  return DonationCampaign(
    id: positiveId(j, 'id'),
    clanId: positiveId(j, 'clanId'),
    version: _nonnegative(j, 'version'),
    status: _enum(j, 'status', {'DRAFT', 'OPEN', 'CLOSED', 'CANCELLED'})!,
    name: optionalText(j, 'name'),
    purpose: optionalText(j, 'purpose'),
    cancellationRules: optionalText(j, 'cancellationRules'),
    supportContact: optionalText(j, 'supportContact'),
    targetAmount: _optionalInt(j, 'targetAmount'),
    eventId: _optionalInt(j, 'eventId', id: true),
    financePlanId: _optionalInt(j, 'financePlanId', id: true),
    fundAccountVersion: _optionalInt(j, 'fundAccountVersion'),
    fundAccountVersionId: _optionalInt(j, 'fundAccountVersionId', id: true),
    opensAt: optionalText(j, 'opensAt'),
    closesAt: optionalText(j, 'closesAt'),
  );
}

FundAccount decodeFundAccount(Map<String, dynamic> j) {
  if (requiredField<String>(j, 'verificationBasis') !=
      'OWNER_DECLARED_NOT_BANK_VERIFIED') {
    _invalid();
  }
  return FundAccount(
      id: positiveId(j, 'id'),
      clanId: positiveId(j, 'clanId'),
      version: _nonnegative(j, 'version'),
      snapshotId: positiveId(j, 'snapshotId'),
      enabled: requiredField<bool>(j, 'enabled'),
      bankSource: requiredField<String>(j, 'bankSource'),
      accountNumber: requiredField<String>(j, 'accountNumber'),
      holderName: requiredField<String>(j, 'holderName'));
}

Donation decodeDonation(Map<String, dynamic> j) => Donation(
      id: positiveId(j, 'id'),
      clanId: positiveId(j, 'clanId'),
      campaignId: _optionalInt(j, 'campaignId', id: true),
      donorId: _optionalInt(j, 'donorId', id: true),
      donorName: optionalText(j, 'donorName'),
      version: _nonnegative(j, 'version'),
      origin: _enum(j, 'origin', {'LEGACY_UNRECONCILED', 'MVP_RECORDED'})!,
      status: _enum(j, 'status', {'PENDING', 'SUCCESS', 'FAILED', 'REFUNDED'},
          nullable: true),
      declaredAmount: _nonnegative(j, 'declaredAmount'),
      confirmedAmount: _optionalInt(j, 'confirmedAmount'),
      refundedAmount: _optionalInt(j, 'refundedAmount'),
      reservedRefundAmount: _optionalInt(j, 'reservedRefundAmount'),
      allocatedAmount: _optionalInt(j, 'allocatedAmount'),
      refundState:
          _enum(j, 'refundState', {'NONE', 'PARTIAL', 'FULL'}, nullable: true),
      refundDue: requiredField<bool>(j, 'refundDue'),
      createdAt: optionalText(j, 'createdAt'),
      paymentMethod: optionalText(j, 'paymentMethod'),
    );

DonationSummary decodeDonationSummary(Map<String, dynamic> j) =>
    DonationSummary(
      originalReceived: _nonnegative(j, 'originalReceived'),
      completedRefund: _nonnegative(j, 'completedRefund'),
      refundReserved: _nonnegative(j, 'refundReserved'),
      netRecordedReceived: _nonnegative(j, 'netRecordedReceived'),
      purposeRecordedAmount: _nonnegative(j, 'purposeRecordedAmount'),
      basis: requiredField<String>(j, 'basis'),
    );

DonationEntry decodeDonationEntry(Map<String, dynamic> j) => DonationEntry(
      id: positiveId(j, 'id'),
      kind: requiredField<String>(j, 'kind'),
      resultVersion: _nonnegative(j, 'resultVersion'),
      amount: _optionalInt(j, 'amount'),
      reason: optionalText(j, 'reason'),
      recordedAt: optionalText(j, 'recordedAt'),
      source: optionalText(j, 'source'),
      actorName: optionalText(j, 'actorName'),
      refundRequestId: j['refundRequestId'] == null
          ? null
          : positiveId(j, 'refundRequestId'),
    );

DonationInstructions decodeInstructions(Map<String, dynamic> j) {
  final qr = Uri.tryParse(requiredField<String>(j, 'qrUrl'));
  final expiry = requiredField<String>(j, 'expiresAt');
  final code = requiredField<String>(j, 'paymentCode');
  final content = requiredField<String>(j, 'transferContent');
  final amount = _nonnegative(j, 'amount');
  final basis = requiredField<String>(j, 'verificationBasis');
  if (qr == null ||
      qr.scheme != 'https' ||
      qr.host != 'vietqr.app' ||
      qr.hasPort ||
      qr.userInfo.isNotEmpty ||
      qr.hasFragment ||
      !(qr.path == '/img' || qr.path.startsWith('/img/')) ||
      !RegExp(r'^VL[A-Z0-9]{16}$').hasMatch(code) ||
      !content.contains(code) ||
      amount == 0 ||
      amount > DonationInput.maxAmount ||
      basis != 'SEPAY_LINKED_ACCOUNT' ||
      !RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{1,9})?$')
          .hasMatch(expiry)) {
    _invalid();
  }
  final deadline = DateTime.tryParse('$expiry+07:00');
  if (deadline == null) _invalid();
  return DonationInstructions(
    snapshotId: positiveId(j, 'snapshotId'),
    bankSource: requiredField<String>(j, 'bankSource'),
    accountNumber: requiredField<String>(j, 'accountNumber'),
    holderName: requiredField<String>(j, 'holderName'),
    verificationBasis: basis,
    paymentCode: code,
    transferContent: content,
    amount: amount,
    qrUri: qr,
    expiresAt: deadline,
  );
}
