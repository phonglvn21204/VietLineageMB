import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/data/repositories/rest_donation_configuration_repository.dart';
import 'package:vietlineage_mobile/domain/models/donation.dart';
import 'package:vietlineage_mobile/domain/models/donation_configuration.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';
import '../api_client_test.dart' show MemoryStore;

void main() {
  test('campaign validation enforces exact wall clock and state', () {
    expect(
        const CampaignInput(name: 'a', opensAt: '2026-12-05T10:00:00.1')
            .valid(),
        isFalse);
    expect(
        const CampaignInput(
                name: 'a',
                opensAt: '2026-12-05T10:00:00',
                closesAt: '2026-12-05T09:00:00')
            .valid(),
        isFalse);
    expect(
        const CampaignInput(
                name: 'a',
                opensAt: '2026-12-05T10:00:00',
                closesAt: '2026-12-05T11:00:00')
            .valid(),
        isTrue);
  });

  test(
      'configuration patch preserves immutable identity and only contact after open',
      () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    final requests = <RequestOptions>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      requests.add(request);
      final data = request.method == 'GET'
          ? {'content': <dynamic>[], 'last': true}
          : request.path.endsWith('/fund-accounts/2')
              ? {
                  'id': 2,
                  'clanId': 7,
                  'version': 4,
                  'snapshotId': 9,
                  'enabled': true,
                  'bankSource': 'TEST',
                  'accountNumber': '00123',
                  'holderName': 'Fixture',
                  'verificationBasis': 'OWNER_DECLARED_NOT_BANK_VERIFIED'
                }
              : {'id': 6, 'clanId': 7, 'version': 5, 'status': 'OPEN'};
      handler.resolve(Response(
          requestOptions: request,
          statusCode: 200,
          data: {'status': 200, 'data': data}));
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('access', 'refresh'));
    final repo = RestDonationConfigurationRepository(api, 7);
    await repo.saveFund(
        const FundAccountInput(
            bankSource: 'TEST',
            accountNumber: '00123',
            holderName: 'Fixture',
            enabled: true),
        original: const FundAccount(
            id: 2,
            clanId: 7,
            version: 3,
            snapshotId: 8,
            enabled: false,
            bankSource: 'TEST',
            accountNumber: '00123',
            holderName: 'Old'));
    expect(requests.last.data,
        {'expectedVersion': 3, 'holderName': 'Fixture', 'enabled': true});
    await repo.saveCampaign(
        const CampaignInput(name: 'Ignored', supportContact: 'Fixture'),
        original: const DonationCampaign(
            id: 6, clanId: 7, version: 4, status: 'OPEN'));
    expect(requests.last.data,
        {'expectedVersion': 4, 'supportContact': 'Fixture'});
  });
}
