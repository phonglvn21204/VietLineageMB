import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/data/repositories/rest_event_feature_repository.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/event_detail.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';
import '../api_client_test.dart' show MemoryStore;

Map<String, dynamic> serverEvent({int clan = 7, int version = 3, String status = 'DRAFT'}) => {
  'id': 11, 'clanId': clan, 'name': 'Giỗ', 'type': 'MEMORIAL',
  'status': status, 'version': version, 'timeZone': 'Asia/Ho_Chi_Minh',
  'startTime': '2026-12-05T08:00:00', 'relatedMemberId': 9, 'relatedTreeId': 4,
};

void main() {
  test('update, publish and reminder use real version fields and bearer', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    final requests = <RequestOptions>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      requests.add(request);
      Object result = serverEvent(version: 4);
      if (request.path.endsWith('/publish')) result = serverEvent(version: 5, status: 'PUBLISHED');
      if (request.path.endsWith('/notification-rules')) {
        result = {'id': 1, 'eventId': 11, 'name': 'Reminder',
          'triggerBeforeMinutes': 1440, 'enabled': true, 'channel': 'IN_APP', 'version': 0};
      }
      handler.resolve(Response(requestOptions: request, statusCode: 200,
        data: {'status': 200, 'data': result}));
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('access', 'refresh'));
    final repo = RestEventFeatureRepository(api);
    final before = await repo.detail(7, 11);
    final saved = await repo.save(7, const EventInput(name: 'Giỗ', type: 'MEMORIAL',
      startTime: '2026-12-05T08:00:00', memberId: 9), original: before);
    final published = await repo.publish(saved);
    await repo.saveReminder(published, 'Reminder', 1440, true);
    expect(requests[1].method, 'PATCH');
    expect((requests[1].data as Map)['expectedVersion'], 4);
    expect((requests[1].data as Map).containsKey('clanId'), isFalse);
    expect(requests[2].data, {'expectedVersion': 4});
    expect((requests[3].data as Map)['expectedEventVersion'], 5);
    expect(requests[3].headers['Authorization'], 'Bearer access');
  });

  test('rejects response from another clan and does not grant owner on 403', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      if (request.path.endsWith('/members')) {
        handler.reject(DioException(requestOptions: request, type: DioExceptionType.badResponse,
          response: Response(requestOptions: request, statusCode: 403)));
      } else {
        handler.resolve(Response(requestOptions: request, statusCode: 200,
          data: {'status': 200, 'data': serverEvent(clan: 99)}));
      }
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('access', 'refresh'));
    final repo = RestEventFeatureRepository(api);
    expect(await repo.isOwner(7), isFalse);
    await expectLater(repo.detail(7, 11), throwsA(isA<AppFailure>()));
  });

  test('read notice sends no body', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      expect(request.path, '/notifications/5/read');
      expect(request.method, 'POST');
      expect(request.data, isNull);
      handler.resolve(Response(requestOptions: request, statusCode: 204));
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('access', 'refresh'));
    await RestEventFeatureRepository(api).markRead(5);
  });
}
