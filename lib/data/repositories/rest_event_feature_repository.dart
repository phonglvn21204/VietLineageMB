import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../api_client/api_error.dart';
import '../../domain/failure.dart';
import '../../domain/models/event_detail.dart';
import '../../domain/models/event_options.dart';
import '../../domain/models/event_reminder.dart';
import '../../domain/models/page_data.dart';
import '../../domain/repositories/event_feature_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/event_feature_mapper.dart';
import '../mappers/json_reader.dart';
import 'rest_clan_repository.dart';
import 'rest_family_tree_repository.dart';

class RestEventFeatureRepository implements EventFeatureRepository {
  RestEventFeatureRepository(this.api);
  final ApiClient api;

  EventDetail _event(Object? raw, int clan, [int? id]) {
    final event = decodeEventDetail(jsonObject(raw));
    if (event.clanId != clan || (id != null && event.id != id)) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return event;
  }

  EventPlace _place(Object? raw, int clan, [int? id]) {
    final place = decodeEventPlace(jsonObject(raw));
    if (place.clanId != clan || (id != null && place.id != id)) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return place;
  }

  List<T> _list<T>(Object? raw, T Function(Map<String, dynamic>) decode) {
    if (raw is! List) throw const AppFailure(AppStrings.invalidResponse);
    return List<T>.unmodifiable(raw.map((item) => decode(jsonObject(item))));
  }

  @override
  Future<bool> isOwner(int clanId) async {
    try {
      await api.get(ApiEndpoints.clanAccounts(clanId),
          query: {'page': 0, 'size': 1});
      return true;
    } on ApiError catch (error) {
      if (error.status == 403 || error.status == 404) return false;
      rethrow;
    }
  }

  @override
  Future<PageData<EventDetail>> month(
          int clanId, int page, String from, String to,
          {String? type, String? status}) async =>
      decodePage(
          await api.get(ApiEndpoints.events(clanId), query: {
            'page': page,
            'size': 100,
            'from': from,
            'to': to,
            if (type != null) 'type': type,
            if (status != null) 'status': status,
          }),
          (json) => _event(json, clanId));

  @override
  Future<PageData<EventDetail>> allEvents(int clanId, int page,
          {String? type, String? status}) async =>
      decodePage(
          await api.get(ApiEndpoints.events(clanId), query: {
            'page': page,
            'size': 100,
            if (type != null) 'type': type,
            if (status != null) 'status': status,
          }),
          (json) => _event(json, clanId));

  @override
  Future<EventMember> member(EventDetail event) async {
    final memberId = event.memberId;
    final treeId = event.treeId;
    if (memberId == null || treeId == null) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    final json = jsonObject(await api.get(ApiEndpoints.familyMember(memberId)));
    if (positiveId(json, 'id') != memberId ||
        positiveId(json, 'familyTreeId') != treeId) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return EventMember(memberId, requiredField<String>(json, 'fullName'),
        treeId: treeId,
        lifeStatus: requiredField<String>(json, 'lifeStatus'),
        archived: requiredField<bool>(json, 'archived'),
        visibility: requiredField<String>(json, 'visibility'),
        generationLevel: json['generationLevel'] == null
            ? null
            : nonnegative(json, 'generationLevel'),
        dateOfBirth: optionalText(json, 'dateOfBirth'),
        dateOfDeath: optionalText(json, 'dateOfDeath'));
  }

  @override
  Future<EventDetail> detail(int clanId, int eventId) async => _event(
      await api.get(ApiEndpoints.event(clanId, eventId)), clanId, eventId);

  @override
  Future<EventDetail> save(int clanId, EventInput input,
      {EventDetail? original}) async {
    if (original != null && original.clanId != clanId) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    final body = encodeEvent(input);
    if (original == null) {
      return _event(await api.post(ApiEndpoints.events(clanId), body), clanId);
    }
    try {
      return _event(
          await api.patch(ApiEndpoints.event(clanId, original.id),
              {'expectedVersion': original.version, ...body}),
          clanId,
          original.id);
    } on ApiError catch (error) {
      if (error.status == 409 && error.code == 'EVENT_VERSION_CONFLICT') {
        throw const EventVersionConflict(AppStrings.conflict);
      }
      rethrow;
    }
  }

  @override
  Future<EventDetail> publish(EventDetail event) async {
    try {
      return _event(
          await api.post(ApiEndpoints.publishEvent(event.clanId, event.id),
              {'expectedVersion': event.version}),
          event.clanId,
          event.id);
    } on ApiError catch (error) {
      if (error.status == 409 && error.code == 'EVENT_VERSION_CONFLICT') {
        throw const EventVersionConflict(AppStrings.conflict);
      }
      rethrow;
    }
  }

  @override
  Future<EventDetail> cancelEvent(EventDetail event) async {
    if (event.status != 'PUBLISHED') {
      throw const AppFailure(AppStrings.conflict);
    }
    return _event(
      await api.post(ApiEndpoints.cancelEvent(event.clanId, event.id),
          {'expectedVersion': event.version}),
      event.clanId,
      event.id,
    );
  }

  @override
  Future<void> deleteDraft(EventDetail event) async {
    if (event.status != 'DRAFT') {
      throw const AppFailure(AppStrings.conflict);
    }
    await api.delete(ApiEndpoints.event(event.clanId, event.id),
        query: {'expectedVersion': event.version});
  }

  @override
  Future<PageData<EventMember>> members(
          int clanId, String query, int page) async =>
      decodePage(
          await api.get(ApiEndpoints.clanMembers(clanId),
              query: {...pageQuery(page), 'q': query}),
          decodeEventMember);

  @override
  Future<PageData<EventOption>> responsible(int clanId, int page) async =>
      decodePage(
          await api.get(ApiEndpoints.responsible(clanId),
              query: pageQuery(page)),
          decodeResponsible);

  @override
  Future<PageData<EventPlace>> places(int clanId, int page) async => decodePage(
      await api.get(ApiEndpoints.locations(clanId), query: pageQuery(page)),
      (json) => _place(json, clanId));

  @override
  Future<EventPlace> place(int clanId, int id) async =>
      _place(await api.get(ApiEndpoints.location(clanId, id)), clanId, id);

  Map<String, dynamic> _placeBody(PlaceDraft input) => {
        'name': input.name.trim(),
        'address': input.address,
        'commune': input.commune,
        'district': input.district,
        'province': input.province,
        'latitude': input.latitude,
        'longitude': input.longitude,
        'locationType': input.type,
        'visibility': input.visibility,
        'description': input.description,
      };

  @override
  Future<EventPlace> createPlace(int clanId, PlaceDraft input) async => _place(
      await api.post(ApiEndpoints.locations(clanId), _placeBody(input)),
      clanId);

  @override
  Future<EventPlace> updatePlace(int clanId, int id, PlaceDraft input) async =>
      _place(
          await api.patch(ApiEndpoints.location(clanId, id), _placeBody(input)),
          clanId,
          id);

  @override
  Future<void> deletePlace(int clanId, int id) async {
    try {
      await api.delete(ApiEndpoints.location(clanId, id));
    } on ApiError catch (error) {
      if (error.code == 'LOCATION_IN_USE') {
        throw const AppFailure(AppStrings.locationInUse);
      }
      rethrow;
    }
  }

  @override
  Future<List<PlaceSuggestion>> suggestions(String query) async => _list(
      await api.get(ApiEndpoints.mapAutocomplete,
          query: {'input': query.trim(), 'limit': 5}),
      (json) => PlaceSuggestion(
          requiredField<String>(json, 'placeId'),
          optionalText(json, 'description') ??
              optionalText(json, 'mainText') ??
              AppStrings.unknownStatus));

  @override
  Future<PlaceDraft> placeSuggestion(String id) async {
    final json = jsonObject(
        await api.get(ApiEndpoints.mapDetail, query: {'placeId': id}));
    if (json['placeId'] != null && json['placeId'] != id) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    return PlaceDraft(
        name: optionalText(json, 'name') ?? '',
        address: optionalText(json, 'formattedAddress'),
        commune: optionalText(json, 'commune'),
        district: optionalText(json, 'district'),
        province: optionalText(json, 'province'),
        latitude: coordinate(json, 'latitude', 90),
        longitude: coordinate(json, 'longitude', 180));
  }

  @override
  Future<AnniversaryPreview> anniversary(
      int clanId, int memberId, int year) async {
    final json = jsonObject(await api.get(
        ApiEndpoints.anniversary(clanId, memberId),
        query: {'year': year}));
    if (json['memberId'] != memberId || json['year'] != year) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return AnniversaryPreview(
        memberId: memberId,
        year: year,
        treeVersion: nonnegative(json, 'treeVersion'),
        memberVersion: nonnegative(json, 'memberVersion'),
        status: requiredField<String>(json, 'status'),
        dates: _list(json['occurrences'],
            (item) => requiredField<String>(item, 'solarDate')));
  }

  // 404 can conceal a resource outside the caller's scope.
  ReminderWriteBlocked? _reminderBlocked(ApiError error) {
    if (error.status == 401 || error.status == 403) {
      return const ReminderWriteBlocked(AppStrings.reminderNoPermission);
    }
    if (error.status == 404) {
      return ReminderWriteBlocked(error.code == 'NOTIFICATION_NOT_FOUND'
          ? AppStrings.reminderDeleted
          : AppStrings.reminderUnavailable);
    }
    if (error.status == 409 && error.code == 'EVENT_STATE_CONFLICT') {
      return const ReminderWriteBlocked(AppStrings.reminderEventCancelled);
    }
    return null;
  }

  @override
  Future<({EventDetail event, EventReminder? rule})> reloadReminder(
      int clanId, int eventId,
      {int? ruleId}) async {
    try {
      if (!await isOwner(clanId)) {
        throw const ReminderWriteBlocked(AppStrings.reminderNoPermission);
      }
      final current = await detail(clanId, eventId);
      if (current.status == 'CANCELLED') {
        throw const ReminderWriteBlocked(AppStrings.reminderEventCancelled);
      }
      // The owner-only rule list rechecks permission even for a new rule.
      final rules = await reminders(clanId, eventId);
      EventReminder? rule;
      if (ruleId != null) {
        for (final candidate in rules) {
          if (candidate.id == ruleId) rule = candidate;
        }
        if (rule == null) {
          throw const ReminderWriteBlocked(AppStrings.reminderDeleted);
        }
      }
      return (event: current, rule: rule);
    } on ApiError catch (error) {
      final blocked = _reminderBlocked(error);
      if (blocked != null) throw blocked;
      rethrow;
    }
  }

  @override
  Future<List<EventReminder>> reminders(int clanId, int eventId) async {
    final result = _list(
        await api.get(ApiEndpoints.reminders(clanId, eventId)), decodeReminder);
    if (result.any((item) => item.eventId != eventId)) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return result;
  }

  @override
  Future<EventReminder> saveReminder(
      EventDetail event, String name, int minutes, bool enabled,
      {EventReminder? original}) async {
    if (original != null && original.eventId != event.id) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    final body = <String, dynamic>{
      'name': name.trim(),
      'triggerBeforeMinutes': minutes,
      'enabled': enabled,
      'channel': 'IN_APP',
      'expectedEventVersion': event.version,
      if (original != null) 'expectedVersion': original.version,
    };
    final path = ApiEndpoints.reminders(event.clanId, event.id);
    final EventReminder result;
    try {
      result = decodeReminder(jsonObject(original == null
          ? await api.post(path, body)
          : await api.put('$path/${original.id}', body)));
    } on ApiError catch (error) {
      if (error.status == 409) {
        if (error.code == 'NOTIFICATION_RULE_VERSION_CONFLICT') {
          throw const ReminderRuleVersionConflict(
              AppStrings.reminderRuleConflict);
        }
        if (error.code == 'EVENT_VERSION_CONFLICT') {
          throw const EventVersionConflict(AppStrings.reminderEventConflict);
        }
      }
      final blocked = _reminderBlocked(error);
      if (blocked != null) throw blocked;
      rethrow;
    }
    if (result.eventId != event.id ||
        (original != null && result.id != original.id)) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return result;
  }

  @override
  Future<PageData<EventNotice>> inbox(int page) async => decodePage(
      await api.get(ApiEndpoints.notifications, query: pageQuery(page)),
      decodeNotice);

  @override
  Future<void> markRead(int id) async {
    await api.postEmpty(ApiEndpoints.notificationRead(id));
  }

  @override
  Future<EventDetail?> resolveNotice(int eventId) async {
    final epoch = api.sessionEpoch;
    final clans = RestClanRepository(api);
    final trees = RestFamilyTreeRepository(api);
    final seen = <int>{};
    for (var page = 0; page < 100; page++) {
      api.requireSessionEpoch(epoch);
      final result = await clans.clans(page);
      for (final clan in result.items) {
        api.requireSessionEpoch(epoch);
        if (!seen.add(clan.id)) continue;
        try {
          // Same authority probe as FE web; the event endpoint verifies scope again.
          await trees.trees(clan.id, 0);
          api.requireSessionEpoch(epoch);
          final event = await detail(clan.id, eventId);
          api.requireSessionEpoch(epoch);
          return event;
        } on ApiError catch (error) {
          if (error.status != 403 && error.status != 404) rethrow;
        }
      }
      if (result.last) return null;
    }
    throw const AppFailure(AppStrings.clanLookupIncomplete);
  }

  EventPreference _preference(Map<String, dynamic> json) {
    final type = requiredField<String>(json, 'eventType');
    if (!EventPreference.types.contains(type) || json['channel'] != 'IN_APP') {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    return EventPreference(type, requiredField<bool>(json, 'enabled'));
  }

  @override
  Future<List<EventPreference>> preferences() async =>
      _list(await api.get(ApiEndpoints.notificationPreferences), _preference);

  @override
  Future<EventPreference> setPreference(String type, bool enabled) async {
    if (!EventPreference.types.contains(type)) {
      throw const AppFailure(AppStrings.badRequest);
    }
    final result = _preference(jsonObject(await api.put(
        ApiEndpoints.notificationPreference(type),
        {'channel': 'IN_APP', 'enabled': enabled})));
    if (result.type != type) throw const AppFailure(AppStrings.invalidResponse);
    return result;
  }
}
