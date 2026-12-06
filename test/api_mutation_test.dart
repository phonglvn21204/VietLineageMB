import 'dart:convert';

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
      handler.reject(DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          response: Response(requestOptions: options, statusCode: 401)));
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('access', 'refresh'));
    await expectLater(
        api.post('/test-only', {'value': 1}),
        throwsA(
            isA<ApiError>().having((error) => error.status, 'status', 401)));
    expect(calls, 1);
  });

  test('a write renews an expired access token once, then sends once',
      () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    final sent = <String>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      sent.add('${options.method} ${options.path} '
          '${options.headers['Authorization'] ?? '-'}');
      final data = options.path == '/auth/refresh'
          ? {'accessToken': 'fresh', 'refreshToken': 'refresh-2'}
          : {'ok': true};
      handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'status': 200, 'message': 'OK', 'data': data}));
    }));
    final store = MemoryStore();
    final api = ApiClient(store, dio: dio);
    // Left on a screen past the 15-minute access token lifetime.
    await api.setSession(TokenPair(
        _jwt(DateTime.now().subtract(const Duration(minutes: 1))), 'refresh'));

    expect(await api.post('/test-only', {'value': 1}), {'ok': true});
    expect(sent, [
      'POST /auth/refresh -',
      'POST /test-only Bearer fresh',
    ]);
    expect(store.pair?.refreshToken, 'refresh-2');
  });

  test('a write with a fresh access token does not refresh first', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    final paths = <String>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      paths.add(options.path);
      handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {'status': 200, 'message': 'OK', 'data': null}));
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(TokenPair(
        _jwt(DateTime.now().add(const Duration(minutes: 10))), 'refresh'));

    await api.post('/test-only', {'value': 1});
    expect(paths, ['/test-only']);
  });
}

/// Minimal unsigned JWT: the app only reads `exp`, the server checks the rest.
String _jwt(DateTime expiry) {
  String part(Map<String, Object> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  return '${part({'alg': 'HS256'})}.'
      '${part({'exp': expiry.millisecondsSinceEpoch ~/ 1000})}.signature';
}
