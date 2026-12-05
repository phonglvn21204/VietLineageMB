import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../api_client/api_error.dart';
import '../../domain/failure.dart';
import '../../domain/models/event_finance.dart';
import '../../domain/models/finance_management.dart';
import '../../domain/models/page_data.dart';
import '../../domain/models/private_photo.dart';
import '../../domain/repositories/finance_management_repository.dart';
import '../../session_store/financial_intent_store.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/event_finance_mapper.dart';
import '../mappers/json_reader.dart';
import '../mappers/private_photo_mapper.dart';
import 'rest_event_finance_repository.dart';

class RestFinanceManagementRepository implements FinanceManagementRepository {
  RestFinanceManagementRepository(
      this.api, this.guard, this.clanId, this.eventId, this.userId)
      : _epoch = api.sessionEpoch;
  final ApiClient api;
  final FinancialIntentGuard guard;
  final int clanId, eventId, userId, _epoch;
  String get _base => ApiEndpoints.finance(clanId, eventId);
  @override
  bool get sessionActive => api.sessionEpoch == _epoch;
  void _require() => api.requireSessionEpoch(_epoch);
  @override
  Future<FinancePlan> plan() async {
    _require();
    return RestEventFinanceRepository(api, clanId, eventId, userId).plan();
  }

  @override
  Future<PageData<FinanceCashReceipt>> cash(int planId, int page) async {
    _require();
    final raw =
        await api.get('$_base/cash-contributions', query: pageQuery(page));
    _require();
    return decodePage(raw, (j) {
      final value = decodeFinanceCash(j);
      if (value.planId != planId) {
        throw const AppFailure(AppStrings.scopeMismatch);
      }
      return value;
    });
  }

  @override
  Future<PageData<FinanceExpense>> expenses(int planId, int page) async {
    _require();
    return RestEventFinanceRepository(api, clanId, eventId, userId)
        .expenses(planId, page);
  }

  @override
  Future<void> execute(FinanceCommand command) async {
    _require();
    try {
      await guard.send<void>(
          slot: 'finance.$userId.$clanId.$eventId',
          body: {
            'path': command.path,
            'method': command.method,
            'body': command.body
          },
          requireSession: _require,
          request: (key) async {
            final raw = command.method == 'PUT'
                ? await api.put('$_base${command.path}', command.body,
                    idempotencyKey: key)
                : await api.post('$_base${command.path}', command.body,
                    idempotencyKey: key);
            _require();
            final j = jsonObject(raw);
            final id = positiveId(j, 'resourceId');
            if (j['resourceType'] != command.resourceType ||
                (command.id != null && id != command.id) ||
                requiredField<int>(j, 'resultVersion') < 0 ||
                requiredField<String>(j, 'state').isEmpty) {
              throw const AppFailure(AppStrings.invalidResponse);
            }
          },
          definitelyRejected: (e) =>
              e is ApiError &&
              const {400, 403, 404, 415, 422}.contains(e.status));
    } on ApiError catch (e) {
      if (const {400, 403, 404, 415, 422}.contains(e.status)) {
        throw FinanceCommandRejected(e.message);
      }
      rethrow;
    }
  }

  @override
  Future<int> proof(int planId, int id, int version, String purpose,
      PrivatePhoto photo) async {
    _require();
    final cash = purpose.startsWith('CASH_');
    final raw = jsonObject(await api.post('$_base/proof-uploads', {
      'expectedVersion': version,
      'purpose': purpose,
      cash ? 'cashContributionId' : 'expenseId': id,
      'mime': photo.mime,
      'sizeBytes': photo.bytes.length
    }));
    _require();
    final ticket = jsonObject(raw['proof']);
    final ticketId = positiveId(ticket, 'id');
    void validate(Map<String, dynamic> value) {
      if (value['planId'] != planId ||
          value['purpose'] != purpose ||
          value[cash ? 'cashContributionId' : 'expenseId'] != id ||
          value['mime'] != photo.mime ||
          value['sizeBytes'] != photo.bytes.length ||
          positiveId(value, 'id') != ticketId) {
        throw const AppFailure(AppStrings.scopeMismatch);
      }
    }

    validate(ticket);
    final upload = decodeSignedPrivateFile(jsonObject(raw['upload']), 'PUT',
        mime: photo.mime);
    await api.putSignedPhoto(upload.url, photo.bytes, upload.headers);
    _require();
    final result = jsonObject(await api.post(
        '$_base/proof-uploads/$ticketId/finalize',
        {'expectedVersion': version}));
    _require();
    validate(result);
    if (result['state'] != 'READY') {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    return ticketId;
  }
}
