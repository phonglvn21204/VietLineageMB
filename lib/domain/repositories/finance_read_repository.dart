import '../models/event_finance.dart';
import '../models/finance_read.dart';
import '../models/page_data.dart';
import '../models/private_photo.dart';

abstract interface class FinanceReadRepository {
  bool get sessionActive;
  Future<FinanceReport> report(int planId);
  Future<FinanceRecordDetail> record(int planId, int id,
      {required bool cash, required bool ownCash});
  Future<SignedPrivateFile> downloadFinanceProof(int proofId);
  Future<PageData<FinanceBookRow>> book(
      int planId, FinanceBookKind kind, int page);
}
