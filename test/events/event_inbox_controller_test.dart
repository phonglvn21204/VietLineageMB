import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vietlineage_mobile/application/events/event_inbox_controller.dart';
import 'package:vietlineage_mobile/domain/models/event_reminder.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/repositories/event_feature_repository.dart';
import 'package:vietlineage_mobile/presentation/events/screens/event_inbox_screen.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

void main() {
  testWidgets('finds Vietnamese notices without accents and clears the query',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = EventInboxController(_InboxRepository());
    addTearDown(controller.dispose);
    await controller.pages.start();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: controller,
      child: const MaterialApp(home: EventInboxScreen()),
    ));
    final search = find.byType(TextField);
    await tester.enterText(search, 'gio');
    await tester.pumpAndSettle();
    expect(find.text('Giỗ cụ Trần Văn Đức'), findsOneWidget);
    await tester.enterText(search, 'khác');
    await tester.pumpAndSettle();
    expect(find.text('Giỗ cụ Trần Văn Đức'), findsNothing);
    await tester.tap(find.byTooltip(AppStrings.clearSearch));
    await tester.pumpAndSettle();
    expect(find.text('Giỗ cụ Trần Văn Đức'), findsOneWidget);
  });

  test('acknowledging a notice updates it without losing loaded pages',
      () async {
    final repository = _InboxRepository();
    final controller = EventInboxController(repository);
    addTearDown(controller.dispose);
    await controller.pages.start();
    await controller.pages.loadNext();

    final marking = controller.read(2);
    expect(controller.pages.items.last.status, 'SENT');
    repository.confirm.complete();
    await marking;

    expect(repository.pages, [0, 1]);
    expect(controller.pages.items.map((notice) => notice.status),
        ['SENT', 'READ']);
    expect(controller.pages.last, isTrue);
  });
}

class _InboxRepository implements EventFeatureRepository {
  final List<int> pages = [];
  final confirm = Completer<void>();

  @override
  Future<PageData<EventNotice>> inbox(int page) async {
    pages.add(page);
    return PageData([
      EventNotice(
        id: page + 1,
        eventId: 7,
        title: 'Giỗ cụ Trần Văn Đức',
        status: 'SENT',
        createdAt: '2026-12-05T09:00:00',
      ),
    ], last: page == 1);
  }

  @override
  Future<void> markRead(int id) => confirm.future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
