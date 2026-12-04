import 'donation.dart';
import 'donation_configuration.dart';
import 'event_calendar.dart';

class RefundRequest {
  const RefundRequest(
      {required this.id,
      required this.version,
      required this.status,
      required this.requested,
      required this.approved,
      required this.completed,
      required this.released,
      required this.outstanding,
      this.bankCode,
      this.accountNumber,
      this.holderName,
      this.requestReason,
      this.decisionReason});
  final int id, version, requested, approved, completed, released, outstanding;
  final String status;
  final String? bankCode,
      accountNumber,
      holderName,
      requestReason,
      decisionReason;
  bool get waiting => status == 'REQUESTED';
  bool get reserved =>
      outstanding > 0 &&
      const {'APPROVED', 'PARTIALLY_COMPLETED'}.contains(status);
}

enum DonationOperation {
  requestRefund,
  approveRefund,
  rejectRefund,
  withdrawRefund,
  releaseRefund,
  rejectClaim,
  confirmClaim,
  recordRefund,
  openIssue;

  bool get donorOnly => this == requestRefund || this == withdrawRefund;
  bool get ownerOnly => this != openIssue && !donorOnly;
  bool get childRequired => const {
        approveRefund,
        rejectRefund,
        withdrawRefund,
        releaseRefund,
        recordRefund
      }.contains(this);

  bool allows(Donation donation, RefundRequest? child,
      {required bool donor, required bool owner}) {
    if (donation.origin != 'MVP_RECORDED' ||
        (donorOnly && !donor) ||
        (ownerOnly && !owner) ||
        (this == openIssue && !owner && !donor)) {
          return false;
        }
    return switch (this) {
      requestRefund => availableRefund(donation) > 0,
      approveRefund || rejectRefund || withdrawRefund => child?.waiting == true,
      releaseRefund || recordRefund => child?.reserved == true,
      rejectClaim || confirmClaim => donation.pending,
      openIssue => true,
    };
  }
}

int availableRefund(Donation value) {
  final received = value.confirmedAmount;
  final refunded = value.refundedAmount;
  final reserved = value.reservedRefundAmount;
  final allocated = value.allocatedAmount;
  if (received == null ||
      refunded == null ||
      reserved == null ||
      allocated == null) {
        return 0;
      }
  final amount = received - refunded - reserved - allocated;
  return amount > 0 ? amount : 0;
}

class DonationOperationInput {
  const DonationOperationInput(
      {required this.action,
      required this.reason,
      this.child,
      this.amount,
      this.bankCode,
      this.accountNumber,
      this.holderName,
      this.noOutstandingTransfer = false,
      this.proofId,
      this.bankReference,
      this.bankOccurredAt,
      this.mismatchConsentId});
  final DonationOperation action;
  final String reason;
  final RefundRequest? child;
  final int? amount;
  final String? bankCode, accountNumber, holderName;
  final bool noOutstandingTransfer;
  final int? proofId, mismatchConsentId;
  final String? bankReference, bankOccurredAt;

  bool valid(Donation donation) {
    if (!validConfigText(reason.trim(), 2000, required: true) ||
        (action.childRequired && child == null)) {
          return false;
        }
    if (action == DonationOperation.requestRefund ||
        action == DonationOperation.approveRefund) {
      final limit = action == DonationOperation.requestRefund
          ? availableRefund(donation)
          : child!.requested < availableRefund(donation)
              ? child!.requested
              : availableRefund(donation);
      if (amount == null ||
          amount! <= 0 ||
          amount! > limit ||
          amount! > DonationInput.maxAmount) {
            return false;
          }
    }
    if (action == DonationOperation.requestRefund) {
      if (!RegExp(r'^[A-Z0-9]{2,20}$').hasMatch(bankCode ?? '') ||
          !RegExp(r'^[A-Za-z0-9]{3,64}$').hasMatch(accountNumber ?? '') ||
          !validConfigText(holderName, 120, required: true) ||
          holderName!.trim().length < 3 ||
          holderName != holderName!.trim()) {
            return false;
          }
    }
    if (action == DonationOperation.confirmClaim ||
        action == DonationOperation.recordRefund) {
      final time = EventCalendar.parse(bankOccurredAt);
      if (amount == null ||
          amount! < 1 ||
          amount! > DonationInput.maxAmount ||
          proofId == null ||
          proofId! < 1 ||
          !validConfigText(bankReference, 128, required: true) ||
          bankReference != bankReference!.trim() ||
          time == null ||
          EventCalendar.wire(time) != bankOccurredAt) {
            return false;
          }
      if (action == DonationOperation.recordRefund &&
          amount! > child!.outstanding) {
            return false;
          }
      if (action == DonationOperation.confirmClaim &&
          amount != donation.declaredAmount &&
          (mismatchConsentId == null || mismatchConsentId! < 1)) {
            return false;
          }
    }
    return action != DonationOperation.releaseRefund || noOutstandingTransfer;
  }
}
