import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../domain/failure.dart';
import '../../domain/models/bank_hub.dart';
import '../../domain/models/page_data.dart';
import '../../domain/repositories/bank_hub_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/bank_hub_mapper.dart';
import '../mappers/json_reader.dart';

class RestBankHubRepository implements BankHubRepository {
  RestBankHubRepository(this.api, this.clanId) : _epoch = api.sessionEpoch;
  final ApiClient api;
  final int clanId, _epoch;

  @override
  bool get sessionActive => api.sessionEpoch == _epoch;
  void _require() => api.requireSessionEpoch(_epoch);

  @override
  Future<BankHubStatus> status() async {
    _require();
    final result = decodeBankStatus(
        jsonObject(await api.get(ApiEndpoints.bankHub(clanId))));
    _require();
    return result;
  }

  @override
  Future<PageData<BankHubAccount>> accounts(int page) async {
    _require();
    final result = decodePage(
        await api.get(ApiEndpoints.bankHubAccounts(clanId),
            query: pageQuery(page)),
        decodeBankAccount);
    _require();
    return result;
  }

  @override
  Future<BankHostedLink> link(BankHubStatus status, BankLinkPurpose purpose,
      {int? accountId}) async {
    _require();
    if (!status.enabled ||
        status.state == 'PENDING' ||
        (purpose == BankLinkPurpose.link) != (accountId == null)) {
      throw const AppFailure(AppStrings.badRequest);
    }
    final result = decodeBankLink(
        jsonObject(await api.post(ApiEndpoints.bankHubLink(clanId), {
          'expectedVersion': status.version,
          'purpose': purpose.wire,
          if (accountId != null) 'accountId': accountId,
        })),
        status.environment,
        purpose);
    _require();
    return result;
  }

  @override
  Future<void> refresh(BankHubAccount account) async {
    _require();
    final result = decodeBankAccount(jsonObject(await api.post(
        ApiEndpoints.bankHubRefresh(clanId, account.id),
        {'expectedVersion': account.version})));
    _require();
    if (result.id != account.id) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
  }
}
