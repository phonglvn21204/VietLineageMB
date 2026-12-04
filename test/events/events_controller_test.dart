import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/events/events_controller.dart';
import 'package:vietlineage_mobile/domain/models/clan_event.dart';
import 'package:vietlineage_mobile/domain/models/event_detail.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/repositories/event_feature_repository.dart';

class CalendarRepository implements EventFeatureRepository {
  final pages = <int>[];
  @override
  Future<bool> isOwner(int clanId) async => false;
  @override
  Future<PageData<EventDetail>> month(int clanId, int page, String from, String to,
      {String? type, String? status}) async {
    pages.add(page);
    return PageData([EventDetail(summary: ClanEvent(id: page + 1, clanId: clanId,
      name: 'Test', status: 'PUBLISHED', startTime: from), type: 'OTHER', version: 0)],
      last: page == 1);
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('month loads all pages and keeps owner false', () async {
    final repo = CalendarRepository();
    final controller = EventsController(7, repo);
    addTearDown(controller.dispose);
    await controller.open();
    expect(repo.pages, [0, 1]);
    expect(controller.items.length, 2);
    expect(controller.owner, isFalse);
    controller.selectDay(DateTime.utc(controller.month.year, controller.month.month, 1));
    expect(controller.visible.length, 2);
  });
}
