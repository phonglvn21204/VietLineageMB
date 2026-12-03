import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/domain/models.dart';
import 'package:vietlineage_mobile/session_store/session_store.dart';

class MemoryStore implements SessionStore {
  TokenPair? pair;
  @override
  Future<TokenPair?> read() async => pair;
  @override
  Future<void> write(TokenPair tokens) async { pair = tokens; }
  @override
  Future<void> clear() async { pair = null; }
}

void main() {
  test('401 refreshes once and retries using rotated token', () async {
    final store = MemoryStore();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    var refreshes = 0;
    var reads = 0;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      if (options.path == '/auth/refresh') {
        refreshes++;
        expect(options.data, {'refreshToken': 'r1'});
        handler.resolve(Response(requestOptions: options, statusCode: 200,
          data: {'status': 200, 'data': {'accessToken': 'a2', 'refreshToken': 'r2'}}));
        return;
      }
      reads++;
      if (options.headers['Authorization'] == 'Bearer a1') {
        handler.reject(DioException(requestOptions: options, type: DioExceptionType.badResponse,
          response: Response(requestOptions: options, statusCode: 401)));
      } else {
        expect(options.headers['Authorization'], 'Bearer a2');
        handler.resolve(Response(requestOptions: options, statusCode: 200,
          data: {'status': 200, 'data': {'id': 1}}));
      }
    }));
    final api = ApiClient(store, dio: dio);
    await api.setSession(const TokenPair('a1', 'r1'));
    expect(await api.get('/users/me'), {'id': 1});
    expect(refreshes, 1);
    expect(reads, 2);
    expect(store.pair?.refreshToken, 'r2');
    dio.close();
  });
}
