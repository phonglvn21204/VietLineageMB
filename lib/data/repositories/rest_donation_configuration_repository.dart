import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../api_client/api_error.dart';
import '../../domain/failure.dart';
import '../../domain/models/donation.dart';
import '../../domain/models/donation_configuration.dart';
import '../../domain/models/page_data.dart';
import '../../domain/repositories/donation_configuration_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/donation_mapper.dart';
import '../mappers/json_reader.dart';

class RestDonationConfigurationRepository
    implements DonationConfigurationRepository {
  RestDonationConfigurationRepository(this.api, this.clanId)
      : _epoch = api.sessionEpoch;
  final ApiClient api;
  @override
  final int clanId;
  final int _epoch;

  @override
  bool get sessionActive => api.sessionEpoch == _epoch;
  void _require() => api.requireSessionEpoch(_epoch);

  Future<dynamic> _get(String path, {Map<String, dynamic>? query}) async {
    _require();
    final value = await api.get(path, query: query);
    _require();
    return value;
  }

  @override
  Future<bool> isOwner() async {
    try {
      await _get(ApiEndpoints.fundAccounts(clanId), query: pageQuery(0));
      return true;
    } on ApiError catch (error) {
      if (error.status == 403 || error.status == 404) return false;
      rethrow;
    }
  }

  Future<void> _owner() async {
    if (!await isOwner()) throw const AppFailure(AppStrings.forbidden);
    _require();
  }

  FundAccount _fund(Map<String, dynamic> j, [int? id]) {
    final result = decodeFundAccount(j);
    if (result.clanId != clanId || (id != null && id != result.id)) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return result;
  }

  DonationCampaign _campaign(Map<String, dynamic> j, [int? id]) {
    final result = decodeCampaign(j);
    if (result.clanId != clanId || (id != null && id != result.id)) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return result;
  }

  @override
  Future<PageData<FundAccount>> funds(int page) async => decodePage(
      await _get(ApiEndpoints.fundAccounts(clanId), query: pageQuery(page)),
      _fund);

  @override
  Future<FundAccount> saveFund(FundAccountInput input,
      {FundAccount? original}) async {
    if (!input.valid(editing: original != null) ||
        (original != null && original.clanId != clanId)) {
      throw const AppFailure(AppStrings.badRequest);
    }
    await _owner();
    final body = <String, dynamic>{
      if (original == null) ...{
        'bankSource': input.bankSource,
        'accountNumber': input.accountNumber,
      } else
        'expectedVersion': original.version,
      'holderName': input.holderName.trim(),
      'enabled': input.enabled,
    };
    final raw = original == null
        ? await api.post(ApiEndpoints.fundAccounts(clanId), body)
        : await api.patch(ApiEndpoints.fundAccount(clanId, original.id), body);
    _require();
    return _fund(jsonObject(raw), original?.id);
  }

  @override
  Future<DonationCampaign> campaign(int id) async => _campaign(
      jsonObject(await _get(ApiEndpoints.donationCampaign(clanId, id))), id);

  @override
  Future<DonationCampaign> saveCampaign(CampaignInput input,
      {DonationCampaign? original}) async {
    if (!input.valid(original: original) ||
        (original != null && original.clanId != clanId) ||
        (input.fund != null && input.fund!.clanId != clanId)) {
      throw const AppFailure(AppStrings.badRequest);
    }
    await _owner();
    final body = <String, dynamic>{
      if (original != null) 'expectedVersion': original.version,
      'supportContact': input.supportContact,
      if (original == null || original.status == 'DRAFT') ...{
        'name': input.name.trim(),
        'purpose': input.purpose,
        'cancellationRules': input.cancellationRules,
        'currency': 'VND',
        'targetAmount': input.targetAmount,
        'opensAt': input.opensAt,
        'closesAt': input.closesAt,
        if (input.changeEvent) 'eventId': input.eventId,
        if (input.changeFund) 'fundAccountId': input.fund?.id,
        if (input.changeFund && input.fund != null)
          'expectedFundAccountVersion': input.fund!.version,
      },
    };
    final raw = original == null
        ? await api.post(ApiEndpoints.donationCampaigns(clanId), body)
        : await api.patch(
            ApiEndpoints.donationCampaign(clanId, original.id), body);
    _require();
    final result = _campaign(jsonObject(raw), original?.id);
    if (result.status != (original?.status ?? 'DRAFT')) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    return result;
  }
}
