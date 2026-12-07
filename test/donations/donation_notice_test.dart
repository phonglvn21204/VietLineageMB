import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/data/repositories/rest_donation_notice_repository.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';

import '../api_client_test.dart' show MemoryStore;

void main() {
  test('notice count and read use account-wide routes without a body',
      () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    final requests = <RequestOptions>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      requests.add(request);
      if (request.method == 'POST') {
        handler.resolve(Response(requestOptions: request, statusCode: 204));
      } else {
        handler.resolve(Response(
            requestOptions: request,
            statusCode: 200,
            data: {'status': 200, 'data': 4}));
      }
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('access', 'refresh'));
    final repo = RestDonationNoticeRepository(api);
    expect(await repo.unreadCount(), 4);
    await repo.markRead(8);
    expect(requests.first.path, '/donations/notifications/unread-count');
    expect(requests.last.path, '/donations/notifications/8/read');
    expect(requests.last.data, isNull);
    expect(requests.last.headers['Authorization'], 'Bearer access');
    await api.clearSession();
    await expectLater(repo.unreadCount(), throwsA(isA<AppFailure>()));
    expect(requests.length, 2);
  });

  test('campaign and refund notices retain distinct authorized targets',
      () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    var invalid = false;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      handler.resolve(Response(
          requestOptions: request,
          statusCode: 200,
          data: {
            'status': 200,
            'data': {
              'last': true,
              'content': [
                {
                  'id': 1,
                  'clanId': 4,
                  'campaignId': 8,
                  if (invalid) 'donationId': 9,
                  'kind': 'CAMPAIGN_OPENED',
                  'title': 'New donation campaign',
                  'status': 'SENT',
                  'createdAt': '2026-12-07T10:00:00'
                },
                {
                  'id': 2,
                  'clanId': 4,
                  'donationId': 10,
                  'refundRequestId': 12,
                  'kind': 'REQUEST_REFUND',
                  'title': 'Donation update',
                  'status': 'SENT',
                  'createdAt': '2026-12-07T10:00:01'
                },
              ],
            }
          }));
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('access', 'refresh'));
    final repo = RestDonationNoticeRepository(api);
    final page = await repo.inbox(0);
    expect(page.items.first.campaignOpened, isTrue);
    expect(page.items.first.campaignId, 8);
    expect(page.items.first.donationId, isNull);
    expect(page.items.last.donationId, 10);
    expect(page.items.last.refundRequestId, 12);
    invalid = true;
    await expectLater(repo.inbox(0), throwsA(isA<AppFailure>()));
  });
}
