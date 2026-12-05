import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/data/mappers/donation_sandbox_mapper.dart';
import 'package:vietlineage_mobile/data/repositories/rest_donation_repository.dart';
import 'package:vietlineage_mobile/domain/models/donation.dart';
import 'package:vietlineage_mobile/domain/models/donation_operation.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';
import 'package:vietlineage_mobile/domain/repositories/donation_repository.dart';
import 'package:vietlineage_mobile/session_store/financial_intent_store.dart';
import '../api_client_test.dart' show MemoryStore;
import 'donation_contract_test.dart' show MemoryIntentStore;

void main() {
  test('sandbox requires an explicit enabled SANDBOX environment', () {
    expect(
        sandboxHubEnabled({'enabled': true, 'environment': 'LIVE'}), isFalse);
    expect(sandboxHubEnabled({'enabled': false, 'environment': 'SANDBOX'}),
        isFalse);
    expect(
        sandboxHubEnabled({'enabled': true, 'environment': 'SANDBOX'}), isTrue);
    expect(sandboxHubEnabled({}), isFalse);
  });

  test('LIVE rejects refund reads and writes before any sandbox endpoint',
      () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    final paths = <String>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      paths.add(request.path);
      handler.resolve(Response(requestOptions: request, statusCode: 200, data: {
        'status': 200,
        'data': {'enabled': true, 'environment': 'LIVE'}
      }));
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('access', 'refresh'));
    final guard = FinancialIntentGuard(MemoryIntentStore());
    final repo = RestDonationRepository(api, guard, 7, 5);
    const donation = Donation(
        id: 8,
        clanId: 7,
        version: 3,
        origin: 'MVP_RECORDED',
        declaredAmount: 100,
        refundDue: false,
        campaignId: 2,
        donorId: 9);
    const request = RefundRequest(
        id: 4,
        version: 1,
        status: 'APPROVED',
        requested: 100,
        approved: 100,
        completed: 0,
        released: 0,
        outstanding: 100);
    expect(await repo.sandboxAvailable(donation), isFalse);
    await expectLater(repo.sandboxRefunds(donation, request),
        throwsA(isA<DonationWriteFailure>()));
    await expectLater(repo.simulateRefund(donation, request, 100),
        throwsA(isA<DonationWriteFailure>()));
    expect(paths.length, 3);
    expect(paths.every((path) => path.endsWith('/bank-hub')), isTrue);
  });
}
