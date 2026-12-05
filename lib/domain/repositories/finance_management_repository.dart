import '../models/event_finance.dart';
import '../models/finance_management.dart';
import '../models/page_data.dart';
import '../models/private_photo.dart';

abstract interface class FinanceManagementRepository {
  bool get sessionActive;
  Future<FinancePlan> plan();
  Future<PageData<FinanceCashReceipt>> cash(int planId, int page);
  Future<PageData<FinanceExpense>> expenses(int planId, int page);
  Future<void> execute(FinanceCommand command);
  Future<int> proof(
      int planId, int id, int version, String purpose, PrivatePhoto photo,
      {bool restart = false});
}
