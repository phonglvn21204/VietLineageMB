import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/api_client/api_error.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';
import 'api_client_test.dart' show MemoryStore;

void main() {
  test('authenticated mutation sends bearer and never replays a 401', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    var calls = 0;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      calls++;
      expect(options.method, 'POST');
      expect(options.headers['Authorization'], 'Bearer access');
      handler.reject(DioException(requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: options, statusCode: 401)));
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('access', 'refresh'));
    await expectLater(api.post('/test-only', {'value': 1}), throwsA(
      isA<ApiError>().having((error) => error.status, 'status', 401)));
    expect(calls, 1);
  });
}
