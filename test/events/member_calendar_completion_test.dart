import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/events/events_controller.dart';
import 'package:vietlineage_mobile/domain/models/clan_event.dart';
import 'package:vietlineage_mobile/domain/models/event_calendar.dart';
import 'package:vietlineage_mobile/domain/models/event_detail.dart';
import 'package:vietlineage_mobile/domain/models/event_options.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/models/vietnamese_search.dart';
import 'package:vietlineage_mobile/domain/repositories/event_feature_repository.dart';

EventDetail sample(int clan, String start,
        {String status = 'PUBLISHED', String? end}) =>
    EventDetail(
        summary: ClanEvent(
            id: status == 'DRAFT' ? 2 : 1,
            clanId: clan,
            name: 'Lễ giỗ Đặng',
            status: status,
            startTime: start),
        type: 'MEMORIAL',
        version: 0,
        locationId: 8,
        endTime: end);

class MemberCalendarRepository implements EventFeatureRepository {
  final ownership = Completer<bool>();
  final monthResult = Completer<PageData<EventDetail>>();
  final monthCalled = Completer<void>();
  bool nextMonthOnly = false;
  @override
  Future<bool> isOwner(int clanId) => ownership.future;
  @override
  Future<PageData<EventDetail>> month(
      int clanId, int page, String from, String to,
      {String? type, String? status}) async {
    if (!monthCalled.isCompleted) monthCalled.complete();
    if (nextMonthOnly) {
      return PageData([
        sample(
            clanId,
            EventCalendar.wire(
                EventCalendar.shift(EventCalendar.vietnamNow(), 1)
                    .add(const Duration(days: 2))))
      ], last: true);
    }
    return monthResult.future;
  }

  @override
  Future<PageData<EventPlace>> places(int clanId, int page) async => PageData([
        EventPlace(8, 'Nhà thờ họ Đặng',
            clanId: clanId, visibility: 'MEMBERS_ONLY', address: 'Hà Nội'),
      ], last: true);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('fold Vietnamese accents, decomposed marks and d stroke', () {
    expect(VietnameseSearch.fold(' LỄ  GIỖ ĐẶNG '), 'le gio dang');
    expect(VietnameseSearch.fold('Đa\u0306\u0323ng'), 'dang');
  });
  test(
      'calendar reads without owner response; hides draft, searches allowed location',
      () async {
    final repo = MemberCalendarRepository();
    final controller = EventsController(7, repo);
    addTearDown(controller.dispose);
    final load = controller.open();
    await repo.monthCalled.future;
    repo.monthResult.complete(PageData([
      sample(7, '2027-01-01T08:00:00'),
      sample(7, '2027-01-01T08:00:00', status: 'DRAFT'),
      sample(99, '2027-01-01T08:00:00'),
    ], last: true));
    await Future<void>.delayed(Duration.zero);
    expect(controller.owner, isNull);
    repo.ownership.complete(false);
    await load;
    expect(controller.items, hasLength(1));
    expect(controller.items.where((event) => event.status == 'DRAFT'), isEmpty);
    expect(controller.items.where((event) => event.clanId != 7), isEmpty);
    await controller.showUnscheduled();
    expect(controller.unscheduledOnly, isFalse);
    repo.nextMonthOnly = true;
    await controller.showUpcoming();
    controller.search('nha tho ho dang');
    expect(controller.visible, hasLength(1));
    controller.search('Lễ giỗ');
    expect(controller.visible, hasLength(1));
  });
  test('disposed clan controller ignores late response', () async {
    final repo = MemberCalendarRepository();
    final controller = EventsController(7, repo);
    final load = controller.open();
    await repo.monthCalled.future;
    controller.dispose();
    repo.ownership.complete(true);
    repo.monthResult
        .complete(PageData([sample(7, '2027-01-01T08:00:00')], last: true));
    await load;
    expect(controller.items, isEmpty);
    expect(controller.active, isFalse);
  });
  test('phase uses Vietnam day boundary and cancellation overrides time', () {
    final event = sample(7, '2026-12-01T23:30:00', end: '2026-12-02T00:00:00');
    expect(
        EventCalendar.phase(event, DateTime.utc(2026, 12, 1, 23)), 'UPCOMING');
    expect(EventCalendar.phase(event, DateTime.utc(2026, 12, 1, 23, 45)),
        'ONGOING');
    expect(EventCalendar.phase(event, DateTime.utc(2026, 12, 2)), 'PAST');
    expect(
        EventCalendar.phase(
            sample(7, '2026-12-01T23:30:00', status: 'CANCELLED')),
        'CANCELLED');
  });
}
