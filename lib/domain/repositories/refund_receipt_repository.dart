import '../models/refund_receipt.dart';
import '../models/donation_proof.dart';
import '../models/private_photo.dart';

abstract interface class RefundReceiptRepository {
  Future<RefundReceipt> refundReceipt(
      int donationId, int requestId, int transferId);
  Future<RefundReceipt> updateRefundReceipt(
      int donationId, RefundReceipt current, RefundReceiptState state,
      {String? reason, int? proofId});
  Future<DonationProofTicket> reserveRefundDispute(
      int donationId, int transferId, PrivatePhoto photo);
  Future<int> finalizeRefundDispute(
      int transferId, DonationProofTicket ticket, PrivatePhoto photo);
  Future<SignedPrivateFile> downloadRefundDispute(
      int donationId, int transferId, int proofId);
}
