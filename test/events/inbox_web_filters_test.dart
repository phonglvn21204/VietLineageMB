import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/events/event_inbox_controller.dart';
import 'package:vietlineage_mobile/domain/models/clan.dart';
import 'package:vietlineage_mobile/domain/models/clan_event.dart';
import 'package:vietlineage_mobile/domain/models/event_detail.dart';
import 'package:vietlineage_mobile/domain/models/event_reminder.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/repositories/clan_repository.dart';
import 'package:vietlineage_mobile/domain/repositories/event_feature_repository.dart';

class _Clans implements ClanRepository {
  @override
  Future<Clan> clan(int id) async => Clan(id: id, name: 'Clan $id');
  @override
  Future<PageData<Clan>> clans(int page) async =>
      const PageData([], last: true);
}

class _Events implements EventFeatureRepository {
  final reads = <int>[];
  final lookups = <int>[];
  @override
  Future<PageData<EventNotice>> inbox(int page) async => PageData([
        EventNotice(
            id: 1,
            eventId: 11,
            title: 'Event reminder',
            status: reads.contains(1) ? 'READ' : 'SENT',
            createdAt: '2026-12-01T00:00:00Z'),
        const EventNotice(
            id: 2,
            eventId: 12,
            title: 'Event reminder',
            status: 'READ',
            createdAt: '2026-12-02T00:00:00Z'),
      ], last: true);
  @override
  Future<EventDetail?> resolveNotice(int eventId) async {
    lookups.add(eventId);
    return EventDetail(
        summary: ClanEvent(
            id: eventId,
            clanId: eventId == 11 ? 7 : 8,
            name: eventId == 11 ? 'Ngày giỗ Nguyễn' : 'Họp họ',
            status: 'PUBLISHED'),
        version: 1,
        type: eventId == 11 ? 'MEMORIAL' : 'CLAN_MEETING');
  }

  @override
  Future<void> markRead(int id) async {
    reads.add(id);
  }

  @override
  Future<List<EventPreference>> preferences() async => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('filters by resolved clan, event type and unaccented event name',
      () async {
    final repo = _Events();
    final controller = EventInboxController(repo, clans: _Clans());
    addTearDown(controller.dispose);
    await controller.open();
    final first = controller.pages.items.first;
    final last = controller.pages.items.last;
    expect(
        controller.matches(first,
            query: 'ngay gio nguyen', filter: 'MEMORIAL', clanId: 7),
        isTrue);
    expect(controller.matches(last, query: '', filter: 'MEMORIAL', clanId: 7),
        isFalse);
    expect(controller.unreadCount, 1);
    expect(controller.availableClans.map((clan) => clan.id), [7, 8]);
    expect(repo.lookups, [11, 12]);
    await controller.readLoaded();
    expect(repo.reads, [1]);
    expect(controller.unreadCount, 0);
  });
}
