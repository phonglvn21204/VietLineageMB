import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/events/events_controller.dart';
import 'package:vietlineage_mobile/domain/models/clan_event.dart';
import 'package:vietlineage_mobile/domain/models/event_detail.dart';
import 'package:vietlineage_mobile/domain/models/event_options.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/repositories/event_feature_repository.dart';
import 'package:vietlineage_mobile/presentation/events/widgets/month_calendar.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

class CalendarRepo implements EventFeatureRepository {
  @override
  Future<bool> isOwner(int clanId) async => false;

  @override
  Future<PageData<EventPlace>> places(int clanId, int page) async =>
      const PageData([], last: true);

  @override
  Future<PageData<EventDetail>> month(
          int clanId, int page, String from, String to,
          {String? type, String? status}) async =>
      const PageData([
        EventDetail(
          summary: ClanEvent(
              id: 1,
              clanId: 7,
              name: 'Giỗ tổ',
              status: 'PUBLISHED',
              startTime: '2026-12-05T08:00:00'),
          version: 1,
          type: 'MEMORIAL',
        ),
      ], last: true);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final scale in [1.0, 2.5]) {
    testWidgets('month calendar at 320x568, text scale $scale', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = EventsController(7, CalendarRepo());
      addTearDown(controller.dispose);
      controller.month = DateTime.utc(2026, 12);
      await controller.open();
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
            body: SingleChildScrollView(
          child: ListenableBuilder(
              listenable: controller,
              builder: (_, __) => MonthCalendar(controller: controller)),
        )),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.circle), findsOneWidget);
      controller.search('khong khop');
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.circle), findsNothing);
      controller.search('gio to');
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.circle), findsOneWidget);
      final day = find.text('5');
      await tester.ensureVisible(day);
      await tester.tap(day);
      await tester.pumpAndSettle();
      expect(controller.selectedDay, DateTime.utc(2026, 12, 5));
      final eventLabel = RegExp('5/12/2026.*Có sự kiện');
      expect(find.bySemanticsLabel(eventLabel), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byTooltip(AppStrings.nextMonth));
      await tester.tap(find.byTooltip(AppStrings.nextMonth));
      await tester.pumpAndSettle();
      expect(controller.month, DateTime.utc(2027, 1));
      expect(tester.takeException(), isNull);
    });
  }
}
