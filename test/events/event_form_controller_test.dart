import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/events/event_form_controller.dart';
import 'package:vietlineage_mobile/application/events/event_calendar.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/clan_event.dart';
import 'package:vietlineage_mobile/domain/models/event_detail.dart';
import 'package:vietlineage_mobile/domain/repositories/event_feature_repository.dart';

class FakeEvents implements EventFeatureRepository {
  int saves = 0, publishes = 0;
  bool failPublish = true;
  @override
  Future<bool> isOwner(int clanId) async => true;
  @override
  Future<EventDetail> save(int clanId, EventInput input, {EventDetail? original}) async {
    saves++;
    return EventDetail(summary: ClanEvent(id: original?.id ?? 9, clanId: clanId,
      name: input.name, status: 'DRAFT', startTime: input.startTime),
      version: saves, type: input.type, endTime: input.endTime);
  }
  @override
  Future<EventDetail> publish(EventDetail event) async {
    publishes++;
    if (failPublish) throw const AppFailure('Test conflict');
    return EventDetail(summary: ClanEvent(id: event.id, clanId: event.clanId,
      name: event.name, status: 'PUBLISHED', startTime: event.startTime),
      version: event.version + 1, type: event.type);
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('partial publish keeps saved draft and retry does not create duplicate', () async {
    final repo = FakeEvents();
    final form = EventFormController(7, repo);
    addTearDown(form.dispose);
    await form.open();
    form.edit(nextName: 'Test', nextType: 'OTHER');
    form.setDate(EventCalendar.vietnamNow().add(const Duration(days: 2)), isEnd: false);
    expect(await form.submit(publishing: true), isNull);
    expect(form.original?.id, 9);
    expect(form.publishFailed, isTrue);
    expect(repo.saves, 1);
    repo.failPublish = false;
    expect((await form.submit(publishing: true))?.status, 'PUBLISHED');
    expect(repo.saves, 1);
    expect(repo.publishes, 2);
  });
  test('invalid end is rejected before network mutation', () async {
    final repo = FakeEvents();
    final form = EventFormController(7, repo);
    addTearDown(form.dispose);
    await form.open();
    form.edit(nextName: 'Test', nextType: 'OTHER');
    form.setDate(DateTime.utc(2027, 1, 1), isEnd: false);
    form.setDate(DateTime.utc(2026, 12, 31), isEnd: true);
    expect(await form.submit(publishing: false), isNull);
    expect(repo.saves, 0);
  });
}
