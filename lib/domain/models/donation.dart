class DonationCampaign {
  const DonationCampaign({
    required this.id,
    required this.clanId,
    required this.version,
    required this.status,
    this.name,
    this.purpose,
    this.cancellationRules,
    this.supportContact,
    this.targetAmount,
    this.eventId,
    this.financePlanId,
    this.fundAccountVersion,
    this.fundAccountVersionId,
    this.opensAt,
    this.closesAt,
  });
  final int id, clanId, version;
  final String status;
  final String? name,
      purpose,
      cancellationRules,
      supportContact,
      opensAt,
      closesAt;
  final int? targetAmount,
      eventId,
      financePlanId,
      fundAccountVersion,
      fundAccountVersionId;

  bool get acceptsDonation => status == 'OPEN' && fundAccountVersion != null;
}

enum CampaignAction {
  open('OPEN'),
  close('CLOSED'),
  cancel('CANCELLED');

  const CampaignAction(this.target);
  final String target;

  bool allows(String status) => switch (this) {
        open => status == 'DRAFT',
        close => status == 'OPEN',
        cancel => const {'DRAFT', 'OPEN', 'CLOSED'}.contains(status),
      };
}

class Donation {
  const Donation({
    required this.id,
    required this.clanId,
    required this.version,
    required this.origin,
    required this.declaredAmount,
    required this.refundDue,
    this.campaignId,
    this.donorId,
    this.donorName,
    this.status,
    this.confirmedAmount,
    this.refundedAmount,
    this.reservedRefundAmount,
    this.allocatedAmount,
    this.refundState,
    this.createdAt,
    this.paymentMethod,
  });
  final int id, clanId, version, declaredAmount;
  final int? campaignId,
      donorId,
      confirmedAmount,
      refundedAmount,
      reservedRefundAmount,
      allocatedAmount;
  final String origin;
  final String? status, refundState, createdAt, paymentMethod, donorName;
  final bool refundDue;
  bool get pending => origin == 'MVP_RECORDED' && status == 'PENDING';
}

class DonationSummary {
  const DonationSummary({
    required this.originalReceived,
    required this.completedRefund,
    required this.refundReserved,
    required this.netRecordedReceived,
    required this.purposeRecordedAmount,
    required this.basis,
  });
  final int originalReceived,
      completedRefund,
      refundReserved,
      netRecordedReceived,
      purposeRecordedAmount;
  final String basis;
}

class DonationInstructions {
  const DonationInstructions({
    required this.snapshotId,
    required this.bankSource,
    required this.accountNumber,
    required this.holderName,
    required this.verificationBasis,
    required this.paymentCode,
    required this.transferContent,
    required this.amount,
    required this.qrUri,
    required this.expiresAt,
  });
  final int snapshotId, amount;
  final String bankSource,
      accountNumber,
      holderName,
      verificationBasis,
      paymentCode,
      transferContent;
  final Uri qrUri;
  final DateTime expiresAt;
  bool expiredAt(DateTime now) => !now.isBefore(expiresAt);
}

class DonationEntry {
  const DonationEntry({
    required this.id,
    required this.kind,
    required this.resultVersion,
    this.amount,
    this.reason,
    this.recordedAt,
    this.source,
    this.refundRequestId,
    this.actorName,
  });
  final int id, resultVersion;
  final String kind;
  final int? amount, refundRequestId;
  final String? reason, recordedAt, source, actorName;
  bool completedRefundFor(int requestId) =>
      refundRequestId == requestId &&
      const {'REFUND_TRANSFER', 'SANDBOX_REFUND'}.contains(kind);
}

class DonationInput {
  const DonationInput({
    required this.amount,
    required this.campaignVersion,
    required this.fundVersion,
    this.message,
  });
  static const maxAmount = 999999999999;
  final int amount, campaignVersion, fundVersion;
  final String? message;

  static int? parseAmount(String value) {
    if (!RegExp(r'^[0-9]+$').hasMatch(value)) return null;
    final n = int.tryParse(value);
    return n != null && n > 0 && n <= maxAmount ? n : null;
  }

  static bool validMessage(String value) =>
      value.trim().length <= 255 &&
      !RegExp(r'[\x00-\x1f\x7f-\x9f]').hasMatch(value);
}
