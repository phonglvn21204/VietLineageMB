import 'private_photo.dart';

enum DonationProofPurpose {
  receipt('DONOR_RECEIPT'),
  review('REVIEW'),
  refund('REFUND_TRANSFER'),
  adjustment('ADJUSTMENT');

  const DonationProofPurpose(this.wire);
  final String wire;
  bool get donor => this == receipt;
}

class DonationProofTicket {
  const DonationProofTicket(
      {required this.id,
      required this.donationId,
      required this.version,
      required this.purpose,
      required this.file,
      this.refundId});
  final int id, donationId, version;
  final DonationProofPurpose purpose;
  final int? refundId;
  final SignedPrivateFile file;
}

class DonationProof {
  const DonationProof(
      {required this.id,
      required this.donationId,
      required this.purpose,
      this.refundId});
  final int id, donationId;
  final DonationProofPurpose purpose;
  final int? refundId;
}
