import '../models/refund_receipt.dart';

abstract interface class RefundReceiptRepository {
  Future<RefundReceipt> refundReceipt(
      int donationId, int requestId, int transferId);
  Future<RefundReceipt> updateRefundReceipt(
      int donationId, RefundReceipt current, RefundReceiptState state,
      {String? reason});
}
