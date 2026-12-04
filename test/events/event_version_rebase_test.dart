import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/events/event_form_controller.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/clan_event.dart';
import 'package:vietlineage_mobile/domain/models/event_detail.dart';
import 'package:vietlineage_mobile/domain/repositories/event_feature_repository.dart';

class ConflictRepository implements EventFeatureRepository {
  int reads = 0;
  int writes = 0;
  EventDetail event(int version, String name, String description) =>
      EventDetail(
          summary: ClanEvent(id: 9, clanId: 7, name: name, status: 'DRAFT'),
          version: version,
          type: 'OTHER',
          description: description);
  @override
  Future<bool> isOwner(int clanId) async => true;
  @override
  Future<EventDetail> detail(int clanId, int eventId) async => ++reads == 1
      ? event(1, 'Original', 'Old')
      : event(2, 'Server name', 'New description');
  @override
  Future<EventDetail> save(int clanId, EventInput input,
      {EventDetail? original}) async {
    writes++;
    if (original?.version == 1) throw const EventVersionConflict('Conflict');
    expect(original?.version, 2);
    expect(input.name, 'My draft');
    expect(input.description, 'New description');
    return event(3, input.name, input.description!);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('409 blocks retry until explicit reload, then keeps edited fields only',
      () async {
    final repo = ConflictRepository();
    final controller = EventFormController(7, repo, eventId: 9);
    addTearDown(controller.dispose);
    await controller.open();
    controller.edit(nextName: 'My draft');
    expect(await controller.submit(publishing: false), isNull);
    expect(controller.versionConflict, isTrue);
    expect(await controller.submit(publishing: false), isNull);
    expect(repo.writes, 1);
    await controller.reloadLatest();
    expect(controller.versionConflict, isFalse);
    expect(controller.name, 'My draft');
    expect(controller.description, 'New description');
    expect(await controller.submit(publishing: false), isNull);
    expect(repo.writes, 1);
    expect(
        (await controller.submit(publishing: false, confirmedReview: true))
            ?.version,
        3);
  });
}
