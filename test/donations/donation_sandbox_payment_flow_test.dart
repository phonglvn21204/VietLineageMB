import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/api_client/api_endpoints.dart';
import 'package:vietlineage_mobile/application/donations/donation_operations_controller.dart';
import 'package:vietlineage_mobile/data/repositories/rest_donation_repository.dart';
import 'package:vietlineage_mobile/domain/models/donation.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';
import 'package:vietlineage_mobile/session_store/financial_intent_store.dart';
import '../api_client_test.dart' show MemoryStore;
import 'donation_contract_test.dart' show MemoryIntentStore, instruction;

void main() {
  test('fixture: QR pending, sandbox submit, refresh and single ledger record',
      () async {
    const clan = 7;
    const campaignId = 2;
    const donorId = 5;
    const donationId = 8;
    const amount = 120000;
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    final api = ApiClient(MemoryStore(), dio: dio);
    final guard = FinancialIntentGuard(MemoryIntentStore());
    await api.setSession(const TokenPair('fixture-member', 'fixture-refresh'));
    final repo = RestDonationRepository(api, guard, clan, donorId);
    var created = false;
    var submitted = false;
    var confirmed = false;
    var createPosts = 0;
    var sandboxPosts = 0;
    Map<String, dynamic> record() => {
          'id': donationId,
          'clanId': clan,
          'campaignId': campaignId,
          'donorId': donorId,
          'version': confirmed ? 2 : 1,
          'origin': 'MVP_RECORDED',
          'status': confirmed ? 'SUCCESS' : 'PENDING',
          'declaredAmount': amount,
          'confirmedAmount': confirmed ? amount : 0,
          'refundDue': false,
        };
    Map<String, dynamic> attempt() => {
          'id': 9,
          'amount': amount,
          'status': confirmed ? 'CONFIRMED' : 'SUBMITTED',
        };
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      void reply(Object data) => handler.resolve(Response(
          requestOptions: request,
          statusCode: 200,
          data: {'status': 200, 'data': data}));
      void deny() => handler.reject(DioException(
          requestOptions: request,
          type: DioExceptionType.badResponse,
          response: Response(requestOptions: request, statusCode: 403)));

      final path = request.path;
      final owner = request.headers['Authorization'] == 'Bearer fixture-owner';
      expect(request.headers['Authorization'],
          anyOf('Bearer fixture-owner', 'Bearer fixture-member'));
      if (request.method == 'POST') {
        expect(owner, isFalse);
        expect(request.headers['Idempotency-Key'], isNotEmpty);
        if (path == ApiEndpoints.createDonation(clan, campaignId)) {
          createPosts++;
          expect(request.data, {
            'amount': amount,
            'currency': 'VND',
            'expectedCampaignVersion': 3,
            'expectedFundAccountVersion': 4,
          });
          expect(created, isFalse);
          created = true;
          reply({'donation': record()});
        } else if (path == ApiEndpoints.donationSandboxPayment(donationId)) {
          sandboxPosts++;
          expect(created, isTrue);
          expect(submitted, isFalse);
          expect(request.data, {
            'expectedVersion': 1,
            'senderAccountNumber': '12345678',
          });
          submitted = true;
          reply(attempt());
        } else {
          fail('Unexpected fixture POST: $path');
        }
        return;
      }
      expect(request.method, 'GET');
      if (path == ApiEndpoints.donationCampaign(clan, campaignId)) {
        reply({
          'id': campaignId,
          'clanId': clan,
          'name': 'Fixture campaign',
          'status': 'OPEN',
          'version': 3,
          'fundAccountVersion': 4,
        });
      } else if (path == ApiEndpoints.bankHub(clan)) {
        if (owner) {
          reply({'enabled': true, 'environment': 'SANDBOX'});
        } else {
          deny();
        }
      } else if (path == ApiEndpoints.donation(donationId)) {
        expect(created, isTrue);
        reply(record());
      } else if (path == ApiEndpoints.donationInstructions(donationId)) {
        expect(confirmed, isFalse);
        reply(instruction());
      } else if (path == ApiEndpoints.donationSandboxPayment(donationId)) {
        expect(owner, isFalse);
        reply({
          'enabled': true,
          'environment': 'SANDBOX',
          'attempt': submitted ? attempt() : null,
        });
      } else if (path == ApiEndpoints.refundRequests(donationId)) {
        reply({'content': [], 'last': true});
      } else if (path == ApiEndpoints.donationLedger(clan)) {
        expect(owner, isTrue);
        expect(request.queryParameters['page'], 0);
        reply({
          'content': [if (confirmed) record()],
          'last': true,
        });
      } else {
        fail('Unexpected fixture GET: $path');
      }
    }));
    final campaign = await repo.campaign(campaignId);
    expect(campaign.acceptsDonation, isTrue);
    final pending = await repo.create(
        campaign.id,
        DonationInput(
            amount: DonationInput.parseAmount('120000')!,
            campaignVersion: campaign.version,
            fundVersion: campaign.fundAccountVersion!));
    expect(pending.id, donationId);
    expect(pending.campaignId, campaignId);
    expect(pending.declaredAmount, amount);
    expect(pending.pending, isTrue);
    final qr = await repo.instructions(pending.id);
    expect(qr.amount, amount);
    expect(qr.paymentCode, 'VLABCDEFGHIJKLMNOP');
    expect(qr.transferContent, contains(qr.paymentCode));
    expect(qr.qrUri.host, 'vietqr.app');

    final controller = DonationOperationsController(repo, pending.id);
    addTearDown(controller.dispose);
    await controller.open();
    expect(controller.error, isNull);
    expect(controller.owner, isFalse);
    expect(controller.donor, isTrue);
    expect((await controller.sandboxState()).paymentReady, isTrue);
    await controller.simulateSandbox('12345678');
    expect(controller.donation!.pending, isTrue);
    final waiting = await controller.sandboxState();
    expect(waiting.attempts.single.status, 'SUBMITTED');
    expect(waiting.paymentReady, isFalse);

    // External fixture acknowledgement, not a SePay webhook or real payment.
    confirmed = true;
    await controller.open();
    expect(controller.error, isNull);
    expect(controller.donation!.id, donationId);
    expect(controller.donation!.status, 'SUCCESS');
    expect(controller.donation!.confirmedAmount, amount);
    final state = await controller.sandboxState();
    expect(state.attempts.single.status, 'CONFIRMED');
    expect(state.paymentReady, isFalse);
    await expectLater(controller.simulateSandbox('12345678'), throwsException);
    expect(createPosts, 1);
    expect(sandboxPosts, 1);

    await api.setSession(const TokenPair('fixture-owner', 'fixture-refresh'));
    expect(repo.sessionActive, isFalse);
    final ownerRepo = RestDonationRepository(api, guard, clan, 1);
    expect(await ownerRepo.isOwner(), isTrue);
    for (var i = 0; i < 2; i++) {
      final ledger = await ownerRepo.ledger(0);
      expect(ledger.last, isTrue);
      expect(ledger.items.single.id, donationId);
      expect(ledger.items.single.confirmedAmount, amount);
      expect(ledger.items.single.status, 'SUCCESS');
    }
  }, timeout: const Timeout(Duration(seconds: 30)));
}
