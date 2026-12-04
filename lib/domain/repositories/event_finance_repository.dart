import '../models/event_finance.dart';
import '../models/page_data.dart';

abstract interface class EventFinanceRepository {
  bool get sessionActive;
  Future<FinancePlan> plan();
  Future<FinanceReport> report(int planId);
  Future<PageData<FinanceCashReceipt>> myCash(int planId, int page);
  Future<PageData<FinanceExpense>> expenses(int planId, int page);
}
