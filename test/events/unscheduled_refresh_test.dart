import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/events/events_controller.dart';
import 'package:vietlineage_mobile/domain/models/clan_event.dart';
import 'package:vietlineage_mobile/domain/models/event_detail.dart';
import 'package:vietlineage_mobile/domain/models/event_options.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/repositories/event_feature_repository.dart';

EventDetail item({required bool draft}) => EventDetail(
    summary: ClanEvent(
        id: draft ? 2 : 1,
        clanId: 7,
        name: 'Test',
        status: draft ? 'DRAFT' : 'PUBLISHED',
        startTime: draft ? null : '2027-01-01T08:00:00'),
    type: 'OTHER',
    version: 1);

class RefreshRepository implements EventFeatureRepository {
  Completer<bool>? permission;
  Completer<PageData<EventDetail>>? pending;
  @override
  Future<bool> isOwner(int clanId) async =>
      permission == null ? true : permission!.future;
  @override
  Future<PageData<EventDetail>> month(
          int clanId, int page, String from, String to,
          {String? type, String? status}) async =>
      PageData([item(draft: false)], last: true);
  @override
  Future<PageData<EventDetail>> allEvents(int clanId, int page,
          {String? type, String? status}) async =>
      pending == null
          ? PageData([item(draft: true)], last: true)
          : pending!.future;
  @override
  Future<PageData<EventPlace>> places(int clanId, int page) async =>
      const PageData([], last: true);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final ownerFirst in [true, false]) {
    for (final allowed in [true, false]) {
      test('unscheduled refresh ownerFirst=$ownerFirst allowed=$allowed',
          () async {
        final repo = RefreshRepository();
        final controller = EventsController(7, repo);
        addTearDown(controller.dispose);
        await controller.open();
        await controller.showUnscheduled();
        expect(controller.visible.single.status, 'DRAFT');
        repo.permission = Completer<bool>();
        repo.pending = Completer<PageData<EventDetail>>();
        final refresh = controller.open();
        if (ownerFirst) {
          repo.permission!.complete(allowed);
          await Future<void>.delayed(Duration.zero);
          repo.pending!.complete(PageData([item(draft: true)], last: true));
        } else {
          repo.pending!.complete(PageData([item(draft: true)], last: true));
          await Future<void>.delayed(Duration.zero);
          expect(controller.visible, isEmpty);
          repo.permission!.complete(allowed);
        }
        await refresh;
        expect(controller.unscheduledOnly, allowed);
        expect(
            controller.visible.single.status, allowed ? 'DRAFT' : 'PUBLISHED');
      });
    }
  }
}
