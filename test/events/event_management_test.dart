import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/events/event_detail_controller.dart';
import 'package:vietlineage_mobile/domain/models/clan_event.dart';
import 'package:vietlineage_mobile/domain/models/event_detail.dart';
import 'package:vietlineage_mobile/domain/models/event_reminder.dart';
import 'package:vietlineage_mobile/domain/repositories/event_feature_repository.dart';

class ManagementRepo implements EventFeatureRepository {
  bool allowed = true;
  bool fail = false;
  String status = 'PUBLISHED';
  int calls = 0;

  EventDetail value() => EventDetail(
      summary: ClanEvent(
          id: 3,
          clanId: 7,
          name: 'Event',
          status: status,
          startTime: '2026-12-05T09:00:00'),
      version: 4,
      type: 'OTHER');

  @override
  Future<EventDetail> detail(int clanId, int eventId) async => value();

  @override
  Future<bool> isOwner(int clanId) async => allowed;

  @override
  Future<List<EventReminder>> reminders(int clanId, int eventId) async => [];

  @override
  Future<EventDetail> cancelEvent(EventDetail event) async {
    calls++;
    expect(event.version, 4);
    if (fail) throw StateError('Conflict');
    status = 'CANCELLED';
    return value();
  }

  @override
  Future<void> deleteDraft(EventDetail event) async {
    calls++;
    expect(event.version, 4);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('cancel requires owner, current version and acknowledgement', () async {
    final repo = ManagementRepo()..allowed = false;
    final c = EventDetailController(7, 3, repo);
    addTearDown(c.dispose);
    await c.open();
    expect(await c.manage(delete: false), false);
    expect(repo.calls, 0);
    repo.allowed = true;
    await c.open();
    repo.fail = true;
    expect(await c.manage(delete: false), false);
    expect(c.managementBlocked, true);
    expect(await c.manage(delete: false), false);
    expect(repo.calls, 1);
    repo.fail = false;
    await c.open();
    expect(await c.manage(delete: false), true);
    expect(c.event!.status, 'CANCELLED');
    expect(await c.manage(delete: false), false);
    expect(repo.calls, 2);
  });

  test('only drafts may be deleted', () async {
    final repo = ManagementRepo();
    final c = EventDetailController(7, 3, repo);
    addTearDown(c.dispose);
    await c.open();
    expect(await c.manage(delete: true), false);
    repo.status = 'DRAFT';
    await c.open();
    expect(await c.manage(delete: true), true);
    expect(repo.calls, 1);
  });
}
