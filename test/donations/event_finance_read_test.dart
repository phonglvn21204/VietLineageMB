import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/application/finance/event_finance_controller.dart';
import 'package:vietlineage_mobile/data/mappers/event_finance_mapper.dart';
import 'package:vietlineage_mobile/data/repositories/rest_event_finance_repository.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';
import '../api_client_test.dart' show MemoryStore;

Map<String, dynamic> planFixture() => {
      'id': 1,
      'clanId': 7,
      'eventId': 11,
      'version': 2,
      'budgetRevision': 1,
      'name': 'Fixture',
      'purpose': 'Fixture',
      'environment': 'SANDBOX',
      'state': 'APPROVED',
      'budgetTotal': 1000000,
      'items': <dynamic>[],
    };

void main() {
  test('finance plan preserves version and integer VND', () {
    final plan = decodeFinancePlan(planFixture());
    expect(plan.version, 2);
    expect(plan.budgetTotal, 1000000);
    expect(
        () => decodeFinancePlan({...planFixture(), 'budgetTotal': 1.5}),
        throwsA(isA<AppFailure>()));
  });

  test('finance scope mismatch does not expose another clan', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      handler.resolve(Response(
          requestOptions: request,
          statusCode: 200,
          data: {
            'status': 200,
            'data': {...planFixture(), 'clanId': 99},
          }));
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('access', 'refresh'));
    final repo = RestEventFinanceRepository(api, 7, 11, 5);
    await expectLater(repo.plan(), throwsA(isA<AppFailure>()));
  });

  test('masked plan 404 is empty and does not fetch other data', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    var calls = 0;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      calls++;
      handler.reject(DioException(
          requestOptions: request,
          type: DioExceptionType.badResponse,
          response: Response(requestOptions: request, statusCode: 404)));
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('access', 'refresh'));
    final controller =
        EventFinanceController(RestEventFinanceRepository(api, 7, 11, 5));
    addTearDown(controller.dispose);
    await controller.open();
    expect(controller.planUnavailable, isTrue);
    expect(controller.plan, isNull);
    expect(controller.report, isNull);
    expect(controller.error, isNull);
    expect(calls, 1);
  });
}
