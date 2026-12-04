import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/application/events/event_detail_controller.dart';
import 'package:vietlineage_mobile/application/events/reminder_edit_controller.dart';
import 'package:vietlineage_mobile/data/repositories/rest_event_feature_repository.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/clan_event.dart';
import 'package:vietlineage_mobile/domain/models/event_detail.dart';
import 'package:vietlineage_mobile/domain/models/event_reminder.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';
import 'package:vietlineage_mobile/domain/repositories/event_feature_repository.dart';
import 'package:vietlineage_mobile/presentation/events/widgets/reminder_card.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';
import '../api_client_test.dart' show MemoryStore;

const initialEvent = EventDetail(
  summary: ClanEvent(id: 11, clanId: 7, name: 'Giỗ tổ', status: 'PUBLISHED'),
  version: 3,
  type: 'OTHER',
);
const initialRule = EventReminder(
    id: 1, eventId: 11, name: 'Old', minutes: 1440, enabled: true, version: 2);
const latestEvent = EventDetail(
  summary: ClanEvent(id: 11, clanId: 7, name: 'Giỗ tổ', status: 'PUBLISHED'),
  version: 5,
  type: 'OTHER',
);
const latestRule = EventReminder(
    id: 1,
    eventId: 11,
    name: 'Server',
    minutes: 720,
    enabled: true,
    version: 4);

Map<String, dynamic> eventJson(String status) => {
      'id': 11,
      'clanId': 7,
      'name': 'Giỗ tổ',
      'type': 'OTHER',
      'status': status,
      'version': 5,
      'timeZone': 'Asia/Ho_Chi_Minh',
    };
Map<String, dynamic> ruleJson() => {
      'id': 1,
      'eventId': 11,
      'name': 'Server',
      'triggerBeforeMinutes': 720,
      'enabled': true,
      'version': 4,
      'channel': 'IN_APP',
    };

class ReminderFixture implements EventFeatureRepository {
  ReminderFixture(this.conflict);
  final AppFailure conflict;
  final writes = <({
    int eventVersion,
    int? ruleVersion,
    String name,
    int minutes,
    bool enabled
  })>[];
  @override
  Future<EventReminder> saveReminder(
      EventDetail event, String name, int minutes, bool enabled,
      {EventReminder? original}) async {
    writes.add((
      eventVersion: event.version,
      ruleVersion: original?.version,
      name: name,
      minutes: minutes,
      enabled: enabled
    ));
    if (writes.length == 1) throw conflict;
    return latestRule;
  }

  @override
  Future<({EventDetail event, EventReminder? rule})> reloadReminder(
      int clanId, int eventId,
      {int? ruleId}) async {
    expect([clanId, eventId, ruleId], [7, 11, 1]);
    return (event: latestEvent, rule: latestRule);
  }

  @override
  Future<bool> isOwner(int clanId) async => true;

  @override
  Future<EventDetail> detail(int clanId, int eventId) async => latestEvent;

  @override
  Future<List<EventReminder>> reminders(int clanId, int eventId) async =>
      [latestRule];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final conflict in const [
    ReminderRuleVersionConflict(AppStrings.reminderRuleConflict),
    EventVersionConflict(AppStrings.reminderEventConflict),
  ]) {
    testWidgets('form retains input and confirms after ${conflict.runtimeType}',
        (tester) async {
      tester.view.physicalSize = const Size(500, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = ReminderFixture(conflict);
      final detail = EventDetailController(7, 11, repo)
        ..event = initialEvent
        ..owner = true
        ..reminders = [initialRule];
      addTearDown(detail.dispose);
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
        body: ListenableBuilder(
            listenable: detail,
            builder: (_, __) => ReminderCard(controller: detail)),
      )));
      await tester.tap(find.byTooltip(AppStrings.editReminder));
      await tester.pumpAndSettle();
      final name = find.byType(TextField).first;
      final minutes = find.byType(TextField).last;
      await tester.enterText(name, 'My draft');
      await tester.enterText(minutes, '90');
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      final save = find.widgetWithText(FilledButton, AppStrings.saveReminder);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text(conflict.message), findsOneWidget);
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      expect(repo.writes.length, 1);
      await tester.tap(find.text(AppStrings.reloadReminderVersion));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(name).controller!.text, 'My draft');
      expect(tester.widget<TextField>(minutes).controller!.text, '90');
      expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
          isFalse);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.reminderConfirm), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, AppStrings.cancel).last);
      await tester.pumpAndSettle();
      expect(repo.writes.length, 1);
      await tester.tap(save);
      await tester.pumpAndSettle();
      await tester.tap(save.last);
      await tester.pumpAndSettle();
      expect(repo.writes.length, 2);
      expect(repo.writes.last, (
        eventVersion: 5,
        ruleVersion: 4,
        name: 'My draft',
        minutes: 90,
        enabled: false
      ));
      expect(find.byType(AlertDialog), findsNothing);
    });
  }

  for (final code in [
    'NOTIFICATION_RULE_VERSION_CONFLICT',
    'EVENT_VERSION_CONFLICT'
  ]) {
    test('HTTP $code maps conflict, reloads and requires explicit confirmation',
        () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
      addTearDown(dio.close);
      final writes = <Map<String, dynamic>>[];
      dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
        Object data;
        if (request.method == 'PUT') {
          writes.add(Map<String, dynamic>.from(request.data as Map));
          if (writes.length == 1) {
            handler.reject(DioException(
                requestOptions: request,
                type: DioExceptionType.badResponse,
                response: Response(
                    requestOptions: request,
                    statusCode: 409,
                    data: {'errorCode': code})));
            return;
          }
          data = ruleJson();
        } else if (request.path.endsWith('/members')) {
          data = {'content': [], 'last': true};
        } else if (request.path.endsWith('/notification-rules')) {
          data = [ruleJson()];
        } else {
          data = eventJson('PUBLISHED');
        }
        handler.resolve(Response(
            requestOptions: request,
            statusCode: 200,
            data: {'status': 200, 'data': data}));
      }));
      final api = ApiClient(MemoryStore(), dio: dio);
      await api.setSession(const TokenPair('access', 'refresh'));
      final editor = ReminderEditController(
          RestEventFeatureRepository(api), initialEvent, initialRule);
      addTearDown(editor.dispose);
      expect(await editor.save('My draft', 90, false), isFalse);
      expect(
          editor.error,
          code == 'EVENT_VERSION_CONFLICT'
              ? AppStrings.reminderEventConflict
              : AppStrings.reminderRuleConflict);
      expect(editor.canSave, isFalse);
      expect(
          await editor.save('My draft', 90, false, confirmed: true), isFalse);
      await editor.reload();
      expect(editor.requiresConfirmation, isTrue);
      expect(await editor.save('My draft', 90, false), isFalse);
      expect(writes.length, 1);
      expect(await editor.save('My draft', 90, false, confirmed: true), isTrue);
      expect(writes.first['expectedVersion'], 2);
      expect(writes.first['expectedEventVersion'], 3);
      expect(writes.last, {
        'name': 'My draft',
        'triggerBeforeMinutes': 90,
        'enabled': false,
        'channel': 'IN_APP',
        'expectedEventVersion': 5,
        'expectedVersion': 4
      });
    });
  }

  for (final scenario in ['deleted', 'cancelled', 'revoked']) {
    test('reload after conflict blocks writes when $scenario', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
      addTearDown(dio.close);
      var writes = 0;
      dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
        Object data;
        if (request.method == 'PUT') {
          writes++;
          handler.reject(DioException(
              requestOptions: request,
              type: DioExceptionType.badResponse,
              response: Response(
                  requestOptions: request,
                  statusCode: 409,
                  data: {'errorCode': 'EVENT_VERSION_CONFLICT'})));
          return;
        } else if (request.path.endsWith('/members')) {
          if (scenario == 'revoked') {
            handler.reject(DioException(
                requestOptions: request,
                type: DioExceptionType.badResponse,
                response: Response(requestOptions: request, statusCode: 403)));
            return;
          }
          data = {'content': [], 'last': true};
        } else if (request.path.endsWith('/notification-rules')) {
          data = scenario == 'deleted' ? [] : [ruleJson()];
        } else {
          data = eventJson(scenario == 'cancelled' ? 'CANCELLED' : 'PUBLISHED');
        }
        handler.resolve(Response(
            requestOptions: request,
            statusCode: 200,
            data: {'status': 200, 'data': data}));
      }));
      final api = ApiClient(MemoryStore(), dio: dio);
      await api.setSession(const TokenPair('access', 'refresh'));
      final editor = ReminderEditController(
          RestEventFeatureRepository(api), initialEvent, initialRule);
      addTearDown(editor.dispose);
      await editor.save('My draft', 90, false);
      await editor.reload();
      expect(editor.blocked, isTrue);
      expect(
          editor.error,
          switch (scenario) {
            'deleted' => AppStrings.reminderDeleted,
            'cancelled' => AppStrings.reminderEventCancelled,
            _ => AppStrings.reminderNoPermission,
          });
      expect(
          await editor.save('My draft', 90, false, confirmed: true), isFalse);
      expect(writes, 1);
    });
  }
}
