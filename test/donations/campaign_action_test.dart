import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/data/repositories/rest_donation_repository.dart';
import 'package:vietlineage_mobile/domain/models/donation.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';
import 'package:vietlineage_mobile/session_store/financial_intent_store.dart';
import '../api_client_test.dart' show MemoryStore;
import 'donation_contract_test.dart' show MemoryIntentStore;

void main() {
  test(
      'campaign actions follow BE lifecycle and cancel sends version and reason',
      () async {
    expect(CampaignAction.open.allows('DRAFT'), isTrue);
    expect(CampaignAction.open.allows('CLOSED'), isFalse);
    expect(CampaignAction.close.allows('DRAFT'), isFalse);
    expect(CampaignAction.cancel.allows('CANCELLED'), isFalse);
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    final requests = <RequestOptions>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      requests.add(request);
      handler.resolve(Response(requestOptions: request, statusCode: 200, data: {
        'status': 200,
        'data': request.method == 'POST'
            ? {'id': 4, 'clanId': 7, 'version': 3, 'status': 'CANCELLED'}
            : <String, dynamic>{},
      }));
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('access', 'refresh'));
    final repo = RestDonationRepository(
        api, FinancialIntentGuard(MemoryIntentStore()), 7, 5);
    final result = await repo.command(
        const DonationCampaign(id: 4, clanId: 7, version: 2, status: 'OPEN'),
        CampaignAction.cancel,
        reason: 'Cancel fixture');
    expect(result.status, 'CANCELLED');
    expect(requests.last.path, '/clans/7/donation-campaigns/4/cancel');
    expect(
        requests.last.data, {'expectedVersion': 2, 'reason': 'Cancel fixture'});
  });
}
