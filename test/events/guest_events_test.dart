import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/application/events/guest_events_controller.dart';
import 'package:vietlineage_mobile/data/repositories/rest_guest_event_repository.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/guest_event.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';
import '../api_client_test.dart' show MemoryStore;

void main() {
  test('guest route parses only valid slug or website path', () {
    expect(
        GuestWebsiteSlug.fromLink('https://example.invalid/families/ho-dang'),
        'ho-dang');
    expect(GuestWebsiteSlug.fromLink('ho-dang'), 'ho-dang');
    expect(
        GuestWebsiteSlug.fromLink('https://example.invalid/clans/7'), isNull);
    expect(GuestWebsiteSlug.fromLink('admin'), isNull);
  });
  test('parses exact Web invitation and separate code, rejects ambiguity', () {
    final code = List.filled(43, 'a').join();
    const link = 'https://example.invalid/families/ho-dang';
    final invitation = GuestInvitation.parse(
        'Mời bạn xem trang dòng họ “Họ Đặng”: $link\nMã truy cập: $code\nMã dùng được 2 lần, đến 04/12/2026.');
    expect(invitation?.slug, 'ho-dang');
    expect(invitation?.code, code);
    expect(GuestInvitation.parse(link, separateCode: code)?.code, code);
    expect(GuestInvitation.parse(link, separateCode: 'wrong'), isNull);
    expect(
        GuestInvitation.parse(
            '$link https://example.invalid/families/ho-nguyen'),
        isNull);
  });
  test(
      'guest grant uses separate header, no bearer; revoked detail clears results',
      () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    var revoked = false;
    var granted = false;
    var networkDown = false;
    var wrong = true;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      expect(request.headers['Authorization'], isNull);
      if (request.path.endsWith('/access')) {
        expect(request.data, {'code': List.filled(43, 'a').join()});
        if (wrong) {
          handler.reject(DioException(
              requestOptions: request,
              type: DioExceptionType.badResponse,
              response: Response(requestOptions: request, statusCode: 404)));
          return;
        }
        granted = true;
        handler
            .resolve(Response(requestOptions: request, statusCode: 200, data: {
          'status': 200,
          'data': {
            'accessToken': 'guest-token',
            'expiresAt': DateTime.now()
                .toUtc()
                .add(const Duration(minutes: 5))
                .toIso8601String()
          }
        }));
        return;
      }
      expect(request.path, '/public/clan-websites/ho-dang/events');
      if (granted) {
        expect(request.headers['X-Website-Access-Token'], 'guest-token');
      }
      if (networkDown) {
        handler.reject(DioException(
            requestOptions: request, type: DioExceptionType.connectionError));
        return;
      }
      if (!granted || revoked) {
        handler.reject(DioException(
            requestOptions: request,
            type: DioExceptionType.badResponse,
            response: Response(requestOptions: request, statusCode: 404)));
      } else {
        handler
            .resolve(Response(requestOptions: request, statusCode: 200, data: {
          'status': 200,
          'data': [
            {
              'id': 2,
              'name': 'Giỗ tổ',
              'type': 'MEMORIAL',
              'timeZone': 'Asia/Ho_Chi_Minh',
              'startTime': '2027-01-01T08:00:00'
            }
          ]
        }));
      }
    }));
    final api = ApiClient(MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('account-token', 'refresh'));
    final controller =
        GuestEventsController('ho-dang', RestGuestEventRepository(api));
    addTearDown(controller.dispose);
    await controller.open();
    expect(controller.needsCode, isTrue);
    await controller.unlock(List.filled(43, 'a').join());
    expect(controller.needsCode, isTrue);
    expect(controller.items, isEmpty);
    wrong = false;
    await controller.unlock(List.filled(43, 'a').join());
    expect(controller.items.single.name, 'Giỗ tổ');
    networkDown = true;
    await controller.detail(2);
    expect(controller.items, isEmpty);
    expect(controller.error, AppStrings.networkError);
    expect(controller.needsCode, isFalse);
    networkDown = false;
    await controller.detail(2);
    expect(controller.selected?.id, 2);
    revoked = true;
    await controller.detail(2);
    expect(controller.selected, isNull);
    expect(controller.items, isEmpty);
    expect(controller.needsCode, isTrue);
  });
  test('changing guest website never forwards previous grant', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      Object data;
      if (request.path.endsWith('/ho-dang/access')) {
        data = {
          'accessToken': 'token-a',
          'expiresAt': DateTime.now()
              .toUtc()
              .add(const Duration(minutes: 5))
              .toIso8601String()
        };
      } else if (request.path.endsWith('/ho-dang/events')) {
        expect(request.headers['X-Website-Access-Token'], 'token-a');
        data = [
          {
            'id': 1,
            'name': 'Event A',
            'type': 'OTHER',
            'timeZone': 'Asia/Ho_Chi_Minh'
          }
        ];
      } else {
        expect(request.path, '/public/clan-websites/ho-nguyen/events');
        expect(request.headers['X-Website-Access-Token'], isNull);
        data = [
          {
            'id': 2,
            'name': 'Event B',
            'type': 'OTHER',
            'timeZone': 'Asia/Ho_Chi_Minh'
          }
        ];
      }
      handler.resolve(Response(
          requestOptions: request,
          statusCode: 200,
          data: {'status': 200, 'data': data}));
    }));
    final repo = RestGuestEventRepository(ApiClient(MemoryStore(), dio: dio));
    final first = GuestEventsController('ho-dang', repo);
    await first.unlock(List.filled(43, 'a').join());
    expect(first.items.single.id, 1);
    first.dispose();
    final second = GuestEventsController('ho-nguyen', repo);
    addTearDown(second.dispose);
    await second.open();
    expect(second.items.single.id, 2);
    expect(first.items, isEmpty);
  });
  test('expired grant fails before network', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    var calls = 0;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      calls++;
      handler.reject(DioException(requestOptions: request));
    }));
    final repository =
        RestGuestEventRepository(ApiClient(MemoryStore(), dio: dio));
    final grant = WebsiteGrant(
        'expired', DateTime.now().toUtc().subtract(const Duration(minutes: 1)));
    await expectLater(
        repository.events('ho-dang', grant: grant),
        throwsA(isA<AppFailure>().having(
            (failure) => failure.message, 'message', AppStrings.guestExpired)));
    expect(calls, 0);
  });
}
