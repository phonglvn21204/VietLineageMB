import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../api_client/api_error.dart';
import '../../domain/failure.dart';
import '../../domain/models/event_finance.dart';
import '../../domain/models/finance_read.dart';
import '../../domain/models/private_photo.dart';
import '../../domain/repositories/finance_read_repository.dart';
import '../../domain/models/page_data.dart';
import '../../domain/repositories/event_finance_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/event_finance_mapper.dart';
import '../mappers/finance_read_mapper.dart';
import '../mappers/private_photo_mapper.dart';
import '../mappers/json_reader.dart';

class RestEventFinanceRepository
    implements EventFinanceRepository, FinanceReadRepository {
  RestEventFinanceRepository(this.api, this.clanId, this.eventId, this.userId)
      : _epoch = api.sessionEpoch;
  final ApiClient api;
  final int clanId, eventId, userId, _epoch;

  @override
  bool get sessionActive => api.sessionEpoch == _epoch;

  Future<dynamic> _get(String path, {int? page}) async {
    api.requireSessionEpoch(_epoch);
    final result =
        await api.get(path, query: page == null ? null : pageQuery(page));
    api.requireSessionEpoch(_epoch);
    return result;
  }

  Never _scope() => throw const AppFailure(AppStrings.scopeMismatch);

  @override
  Future<FinancePlan> plan() async {
    try {
      final item = decodeFinancePlan(
          jsonObject(await _get(ApiEndpoints.financePlan(clanId, eventId))));
      if (item.clanId != clanId || item.eventId != eventId) _scope();
      return item;
    } on ApiError catch (error) {
      if (error.status == 404) {
        throw const FinancePlanUnavailable(AppStrings.financePlanNotVisible);
      }
      rethrow;
    }
  }

  @override
  Future<FinanceReport> report(int planId) async {
    final item = decodeFinanceReport(
        jsonObject(await _get(ApiEndpoints.financeReport(clanId, eventId))));
    if (item.eventId != eventId || item.planId != planId) _scope();
    return item;
  }

  @override
  Future<PageData<FinanceCashReceipt>> myCash(int planId, int page) async =>
      decodePage(
          await _get(ApiEndpoints.financeMyCash(clanId, eventId), page: page),
          (json) {
        final item = decodeFinanceCash(json);
        if (item.planId != planId || item.donorId != userId) _scope();
        return item;
      });

  @override
  Future<PageData<FinanceExpense>> expenses(int planId, int page) async =>
      decodePage(
          await _get(ApiEndpoints.financeExpenses(clanId, eventId), page: page),
          (json) {
        final item = decodeFinanceExpense(json);
        if (item.planId != planId) _scope();
        return item;
      });

  @override
  Future<FinanceRecordDetail> record(int planId, int id,
      {required bool cash, required bool ownCash}) async {
    final path = cash
        ? ApiEndpoints.financeCashDetail(clanId, eventId, id)
        : ApiEndpoints.financeExpenseDetail(clanId, eventId, id);
    final value =
        decodeFinanceRecord(jsonObject(await _get(path)), cash: cash);
    if (value.planId != planId ||
        value.id != id ||
        (cash && ownCash && value.cash!.donorId != userId)) {
      _scope();
    }
    return value;
  }

  @override
  Future<SignedPrivateFile> downloadFinanceProof(int proofId) async =>
      decodeSignedPrivateFile(
          jsonObject(await _get(
              ApiEndpoints.financeProofDownload(clanId, eventId, proofId))),
          'GET');

  @override
  Future<PageData<FinanceBookRow>> book(
          int planId, FinanceBookKind kind, int page) async =>
      decodePage(
          await _get(ApiEndpoints.financeBook(clanId, eventId, kind.name),
              page: page),
          (json) => decodeFinanceBook(json, kind, planId));
}
