import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/application/donations/donation_operations_controller.dart';
import 'package:vietlineage_mobile/data/repositories/rest_donation_repository.dart';
import 'package:vietlineage_mobile/domain/models/donation.dart';
import 'package:vietlineage_mobile/domain/models/donation_operation.dart';
import 'package:vietlineage_mobile/domain/models/donation_sandbox.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';
import 'package:vietlineage_mobile/domain/repositories/donation_repository.dart';
import 'package:vietlineage_mobile/domain/repositories/donation_sandbox_repository.dart';
import 'package:vietlineage_mobile/session_store/financial_intent_store.dart';
import '../api_client_test.dart' show MemoryStore;
import 'donation_contract_test.dart' show MemoryIntentStore;

Donation donation({int version = 3, String status = 'SUCCESS'}) => Donation(
    id: 8,
    clanId: 7,
    version: version,
    origin: 'MVP_RECORDED',
    declaredAmount: 100,
    refundDue: false,
    campaignId: 2,
    donorId: 5,
    status: status);

RefundRequest refund({int version = 1, int completed = 0}) => RefundRequest(
    id: 4,
    version: version,
    status: completed == 0 ? 'APPROVED' : 'PARTIALLY_COMPLETED',
    requested: 100,
    approved: 100,
    completed: completed,
    released: 0,
    outstanding: 100 - completed);

class FakeSandboxRepository
    implements DonationRepository, DonationSandboxRepository {
  Donation current = donation();
  RefundRequest child = refund();
  bool owner = true;
  final attempts = <SandboxAttempt>[];
  final sent = <(int, int, int)>[];

  @override
  int get clanId => 7;
  @override
  int get userId => 5;
  @override
  bool get sessionActive => true;
  @override
  Future<bool> isOwner() async => owner;
  @override
  Future<Donation> detail(int id) async => current;
  @override
  Future<PageData<RefundRequest>> refunds(int id, int page) async =>
      PageData([child], last: true);
  @override
  Future<bool> sandboxAvailable(Donation value) async => owner;
  @override
  Future<SandboxState> sandboxPayment(Donation value) async =>
      const SandboxState(enabled: true, attempts: []);
  @override
  Future<List<SandboxAttempt>> refundAttempts(
          Donation value, RefundRequest request) async =>
      List.of(attempts);
  @override
  Future<SandboxState> sandboxRefunds(
          Donation value, RefundRequest request) async =>
      SandboxState(enabled: owner, attempts: List.of(attempts));
  @override
  Future<void> simulateRefund(
      Donation value, RefundRequest request, int amount) async {
    sent.add((value.version, request.version, amount));
    current = donation(version: current.version + 1);
    child = refund(
        version: child.version + 1, completed: child.completed + amount);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

void main() {
  test('donor payment capability requires no Bank Hub access', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    final requests = <RequestOptions>[];
    var environment = 'SANDBOX';
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      requests.add(request);
      if (!request.path.endsWith('/sandbox-payments')) {
        handler.reject(DioException(
            requestOptions: request,
            response: Response(requestOptions: request, statusCode: 403),
            type: DioExceptionType.badResponse));
        return;
      }
      handler.resolve(Response(requestOptions: request, statusCode: 200, data: {
        'status': 200,
        'data': request.method == 'POST'
            ? {'id': 1, 'amount': 100, 'status': 'SUBMITTED'}
            : {'enabled': true, 'environment': environment, 'attempt': null}
      }));
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('access', 'refresh'));
    final repo = RestDonationRepository(
        api, FinancialIntentGuard(MemoryIntentStore()), 7, 5);
    final value = donation(status: 'PENDING');
    expect((await repo.sandboxPayment(value)).enabled, isTrue);
    await repo.simulatePayment(value, '12345678');
    expect(requests.last.method, 'POST');
    expect(requests.last.data, {
      'expectedVersion': 3,
      'senderAccountNumber': '12345678'
    });
    environment = 'LIVE';
    expect((await repo.sandboxPayment(value)).enabled, isFalse);
    await expectLater(repo.simulatePayment(value, '12345678'),
        throwsA(isA<DonationWriteFailure>()));
    expect(requests.where((item) => item.method == 'POST').length, 1);
    expect(
        requests.every((item) => item.path.endsWith('/sandbox-payments')),
        isTrue);
  });

  test('normal donor can open payment simulator but not refund simulator',
      () async {
    final repo = FakeSandboxRepository()
      ..owner = false
      ..current = donation(status: 'PENDING');
    final controller = DonationOperationsController(repo, 8);
    addTearDown(controller.dispose);
    await controller.open();
    expect(controller.sandboxPaymentEnabled, isTrue);
    expect(controller.sandboxEnabled, isFalse);
    expect((await controller.sandboxState()).paymentReady, isTrue);
    await expectLater(controller.sandboxState(repo.child), throwsException);
  });

  test('manual refund actions are blocked until every attempt confirms',
      () async {
    final repo = FakeSandboxRepository();
    final controller = DonationOperationsController(repo, 8);
    addTearDown(controller.dispose);
    for (final status in ['SUBMITTING', 'SUBMITTED', 'UNKNOWN']) {
      repo.attempts
        ..clear()
        ..add(SandboxAttempt(id: 1, amount: 20, status: status));
      await controller.open();
      expect(controller.allows(DonationOperation.releaseRefund, repo.child),
          isFalse);
      expect(controller.allows(DonationOperation.recordRefund, repo.child),
          isFalse);
    }
    repo.attempts
      ..clear()
      ..add(const SandboxAttempt(id: 1, amount: 20, status: 'CONFIRMED'));
    await controller.open();
    expect(controller.allows(DonationOperation.releaseRefund, repo.child),
        isTrue);
    expect(controller.allows(DonationOperation.recordRefund, repo.child),
        isTrue);
  });

  test('state conflict clears intent, generic 409 retains it', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    final store = MemoryIntentStore();
    var code = 'DONATION_STATE_CONFLICT';
    var posts = 0;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      if (request.method == 'POST') {
        posts++;
        handler.reject(DioException(
            requestOptions: request,
            type: DioExceptionType.badResponse,
            response: Response(
                requestOptions: request,
                statusCode: 409,
                data: {'errorCode': code})));
      } else {
        handler.resolve(
            Response(requestOptions: request, statusCode: 200, data: {
          'status': 200,
          'data': request.path.endsWith('/sandbox-transfers')
              ? <dynamic>[]
              : <String, dynamic>{}
        }));
      }
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('access', 'refresh'));
    final repo = RestDonationRepository(api, FinancialIntentGuard(store), 7, 5);
    final input = DonationOperationInput(
        action: DonationOperation.releaseRefund,
        reason: 'Fixture',
        child: refund(),
        noOutstandingTransfer: true);
    await expectLater(
        repo.financialOperation(donation(), input),
        throwsA(isA<DonationWriteFailure>().having(
            (error) => error.problem, 'problem', DonationWriteProblem.rejected)));
    expect(store.values, isEmpty);
    code = 'UNRECOGNIZED_CONFLICT';
    await expectLater(repo.financialOperation(donation(), input),
        throwsException);
    expect(store.values, isNotEmpty);
    expect(posts, 2);
  });

  test('partial refund refreshes versions and remaining amount in same modal',
      () async {
    final repo = FakeSandboxRepository();
    final controller = DonationOperationsController(repo, 8);
    addTearDown(controller.dispose);
    await controller.open();
    final original = repo.child;
    expect((await controller.sandboxState(original)).maxAmount, 100);
    await controller.simulateSandbox('40', original);
    expect((await controller.sandboxState(original)).maxAmount, 60);
    await controller.simulateSandbox('30', original);
    expect(repo.sent, [(3, 1, 40), (4, 2, 30)]);
    expect((await controller.sandboxState(original)).maxAmount, 30);
    repo.current = donation(version: 6);
    repo.child = refund(version: 4, completed: 80);
    await expectLater(controller.simulateSandbox('25', original),
        throwsException);
    expect(repo.sent.length, 2);
    expect((await controller.sandboxState(original)).maxAmount, 20);
    await expectLater(controller.simulateSandbox('25', original),
        throwsException);
    expect(repo.sent.length, 2);
  });
}
