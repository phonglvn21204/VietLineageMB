import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/data/repositories/rest_event_feature_repository.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';
import '../api_client_test.dart' show MemoryStore;

void main() {
  test(
      'notifications resolve correct event across two readable clans and skip missing',
      () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    final detailPaths = <String>[];
    var revoked = false;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      Object data;
      if (request.path == '/clans') {
        data = {
          'last': true,
          'content': [
            {'id': 7, 'name': 'Clan A'},
            {'id': 8, 'name': 'Clan B'}
          ]
        };
      } else if (request.path == '/family-trees') {
        if (revoked && request.queryParameters['clanId'] == 8) {
          handler.reject(DioException(
              requestOptions: request,
              type: DioExceptionType.badResponse,
              response: Response(requestOptions: request, statusCode: 403)));
          return;
        }
        data = {'last': true, 'content': []};
      } else {
        detailPaths.add(request.path);
        final match =
            RegExp(r'^/clans/(\d+)/events/(\d+)$').firstMatch(request.path)!;
        final clanId = int.parse(match[1]!);
        final eventId = int.parse(match[2]!);
        if (!((eventId == 11 && clanId == 7) ||
            (eventId == 12 && clanId == 8))) {
          handler.reject(DioException(
              requestOptions: request,
              type: DioExceptionType.badResponse,
              response: Response(requestOptions: request, statusCode: 404)));
          return;
        }
        data = {
          'id': eventId,
          'clanId': clanId,
          'name': 'Event',
          'type': 'OTHER',
          'status': 'PUBLISHED',
          'version': 1,
          'timeZone': 'Asia/Ho_Chi_Minh',
          'startTime': '2027-01-01T08:00:00'
        };
      }
      handler.resolve(Response(
          requestOptions: request,
          statusCode: 200,
          data: {'status': 200, 'data': data}));
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('access', 'refresh'));
    final repository = RestEventFeatureRepository(api);
    expect((await repository.resolveNotice(11))?.clanId, 7);
    expect((await repository.resolveNotice(12))?.clanId, 8);
    expect(await repository.resolveNotice(99), isNull);
    revoked = true;
    expect(await repository.resolveNotice(12), isNull);
    expect(
        detailPaths, containsAll(['/clans/7/events/12', '/clans/8/events/12']));
  });
  test('preference write uses IN_APP only and verifies response type',
      () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      expect(request.path, '/notifications/preferences/MEMORIAL');
      expect(request.method, 'PUT');
      expect(request.data, {'channel': 'IN_APP', 'enabled': false});
      handler.resolve(Response(requestOptions: request, statusCode: 200, data: {
        'status': 200,
        'data': {'eventType': 'MEMORIAL', 'channel': 'IN_APP', 'enabled': false}
      }));
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('access', 'refresh'));
    expect(
        (await RestEventFeatureRepository(api).setPreference('MEMORIAL', false))
            .enabled,
        isFalse);
  });
}
