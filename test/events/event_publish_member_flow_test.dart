import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/api_client/api_endpoints.dart';
import 'package:vietlineage_mobile/application/events/event_detail_controller.dart';
import 'package:vietlineage_mobile/application/events/event_form_controller.dart';
import 'package:vietlineage_mobile/application/events/events_controller.dart';
import 'package:vietlineage_mobile/data/repositories/rest_auth_repository.dart';
import 'package:vietlineage_mobile/data/repositories/rest_event_feature_repository.dart';
import 'package:vietlineage_mobile/domain/models/event_calendar.dart';
import 'package:vietlineage_mobile/shared_ui/utils/date_formatter.dart';
import '../api_client_test.dart' show MemoryStore;

void main() {
  test('fixture: owner publishes and member reads the same calendar event',
      () async {
    const clanId = 7;
    const eventId = 11;
    final now = EventCalendar.vietnamNow();
    final start = DateTime.utc(now.year, now.month, now.day + 2, 23, 30);
    final wire = EventCalendar.wire(start);
    final name = 'Họp họ fixture ${now.microsecondsSinceEpoch}';
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
    addTearDown(dio.close);
    final api = ApiClient(MemoryStore(), dio: dio);
    final auth = RestAuthRepository(api);
    final repo = RestEventFeatureRepository(api);
    final writes = <String>[];
    Map<String, dynamic>? saved;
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
      if (path == ApiEndpoints.login && request.method == 'POST') {
        final email = (request.data as Map)['email'];
        final isOwner = email == 'owner@example.invalid';
        expect(email, anyOf('owner@example.invalid', 'member@example.invalid'));
        reply({
          'accessToken': isOwner ? 'fixture-owner' : 'fixture-member',
          'refreshToken': 'fixture-refresh',
          'user': {
            'id': isOwner ? 1 : 2,
            'email': email,
            'fullName': isOwner ? 'Owner fixture' : 'Member fixture',
            'emailVerified': true,
            'phoneVerified': true,
          },
        });
        return;
      }
      if (path == ApiEndpoints.logout) {
        handler.resolve(Response(requestOptions: request, statusCode: 204));
        return;
      }
      expect(request.headers['Authorization'],
          anyOf('Bearer fixture-owner', 'Bearer fixture-member'));
      if (request.method == 'GET') {
        if (path == ApiEndpoints.clanAccounts(clanId)) {
          if (owner) {
            reply({'content': [], 'last': true});
          } else {
            deny();
          }
        } else if (path == ApiEndpoints.locations(clanId)) {
          reply({'content': [], 'last': true});
        } else if (path == ApiEndpoints.events(clanId)) {
          expect(request.queryParameters['from'], EventCalendar.from(start));
          expect(request.queryParameters['to'], EventCalendar.to(start));
          reply({
            'content': [if (saved != null) saved],
            'last': true,
          });
        } else if (path == ApiEndpoints.event(clanId, eventId)) {
          reply(saved!);
        } else {
          fail('Unexpected fixture GET: $path');
        }
        return;
      }
      writes.add(path);
      expect(owner, isTrue);
      if (path == ApiEndpoints.events(clanId)) {
        expect(request.method, 'POST');
        expect((request.data as Map)['name'], name);
        expect((request.data as Map)['startTime'], wire);
        expect(saved, isNull);
        saved = {
          'id': eventId,
          'clanId': clanId,
          'name': name,
          'type': 'OTHER',
          'status': 'DRAFT',
          'version': 1,
          'timeZone': 'Asia/Ho_Chi_Minh',
          'startTime': wire,
        };
        reply(saved!);
      } else if (path == ApiEndpoints.publishEvent(clanId, eventId)) {
        expect(request.method, 'POST');
        expect(request.data, {'expectedVersion': 1});
        expect(saved!['status'], 'DRAFT');
        saved = {...saved!, 'status': 'PUBLISHED', 'version': 2};
        reply(saved!);
      } else {
        fail('Unexpected fixture mutation: $path');
      }
    }));
    final owner = await auth.login('owner@example.invalid', 'fixture');
    expect(owner.id, 1);
    final form = EventFormController(clanId, repo);
    addTearDown(form.dispose);
    await form.open();
    expect(form.owner, isTrue);
    form.edit(nextName: name, nextType: 'OTHER');
    form.setDate(start, isEnd: false);
    final published = await form.submit(publishing: true);
    expect(published, isNotNull);
    expect(published!.id, eventId);
    expect(published.name, name);
    expect(published.startTime, wire);
    expect(published.status, 'PUBLISHED');
    expect(published.version, 2);

    await auth.logout();
    final member = await auth.login('member@example.invalid', 'fixture');
    expect(member.id, 2);
    final calendar = EventsController(clanId, repo)
      ..month = EventCalendar.month(start);
    addTearDown(calendar.dispose);
    await calendar.open();
    expect(calendar.error, isNull);
    expect(calendar.owner, isFalse);
    final listed = calendar.eventsOn(start).single;
    expect(listed.id, published.id);
    expect(listed.name, name);
    expect(listed.status, 'PUBLISHED');
    expect(listed.startTime, wire);
    calendar.selectDay(start);
    expect(calendar.visible.single.id, eventId);
    await calendar.showUnscheduled();
    expect(calendar.unscheduledOnly, isFalse);

    final detail = EventDetailController(clanId, listed.id, repo);
    addTearDown(detail.dispose);
    await detail.open();
    expect(detail.error, isNull);
    expect(detail.owner, isFalse);
    expect(detail.event!.id, eventId);
    expect(detail.event!.name, name);
    expect(detail.event!.status, 'PUBLISHED');
    expect(detail.event!.startTime, wire);
    final parts = EventCalendar.dayKey(start).split('-');
    expect(DateFormatter.eventTime(detail.event!.startTime),
        '${parts[2]}/${parts[1]}/${parts[0]} · 23:30');
    expect(await detail.manage(delete: false), isFalse);
    expect(await detail.manage(delete: true), isFalse);
    expect(detail.editReminder(null), isNull);
    final memberForm = EventFormController(clanId, repo);
    addTearDown(memberForm.dispose);
    await memberForm.open();
    expect(memberForm.owner, isFalse);
    expect(await memberForm.submit(publishing: true), isNull);
    expect(writes, [
      ApiEndpoints.events(clanId),
      ApiEndpoints.publishEvent(clanId, eventId),
    ]);
  }, timeout: const Timeout(Duration(seconds: 30)));
}
