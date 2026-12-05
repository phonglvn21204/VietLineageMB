import '../models/event_detail.dart';
import '../models/event_options.dart';
import '../models/event_reminder.dart';
import '../models/page_data.dart';

abstract interface class EventFeatureRepository {
  Future<bool> isOwner(int clanId);
  Future<PageData<EventDetail>> month(
      int clanId, int page, String from, String to,
      {String? type, String? status});
  Future<PageData<EventDetail>> allEvents(int clanId, int page,
      {String? type, String? status});
  Future<EventMember> member(EventDetail event);
  Future<EventDetail> detail(int clanId, int eventId);
  Future<EventDetail> save(int clanId, EventInput input,
      {EventDetail? original});
  Future<EventDetail> publish(EventDetail event);
  Future<EventDetail> cancelEvent(EventDetail event);
  Future<void> deleteDraft(EventDetail event);
  Future<PageData<EventMember>> members(int clanId, String query, int page);
  Future<PageData<EventOption>> responsible(int clanId, int page);
  Future<PageData<EventPlace>> places(int clanId, int page);
  Future<EventPlace> place(int clanId, int id);
  Future<EventPlace> createPlace(int clanId, PlaceDraft input);
  Future<EventPlace> updatePlace(int clanId, int id, PlaceDraft input);
  Future<void> deletePlace(int clanId, int id);
  Future<List<PlaceSuggestion>> suggestions(String query);
  Future<PlaceDraft> placeSuggestion(String id);
  Future<AnniversaryPreview> anniversary(int clanId, int memberId, int year);
  Future<({EventDetail event, EventReminder? rule})> reloadReminder(
      int clanId, int eventId,
      {int? ruleId});
  Future<List<EventReminder>> reminders(int clanId, int eventId);
  Future<EventReminder> saveReminder(
      EventDetail event, String name, int minutes, bool enabled,
      {EventReminder? original});
  Future<PageData<EventNotice>> inbox(int page);
  Future<void> markRead(int id);
  Future<EventDetail?> resolveNotice(int eventId);
  Future<List<EventPreference>> preferences();
  Future<EventPreference> setPreference(String type, bool enabled);
}
