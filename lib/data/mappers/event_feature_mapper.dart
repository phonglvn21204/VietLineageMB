import '../../domain/failure.dart';
import '../../domain/models/event_detail.dart';
import '../../domain/models/clan_event.dart';
import '../../domain/models/event_options.dart';
import '../../domain/models/event_reminder.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../../domain/models/event_calendar.dart';
import 'json_reader.dart';

int? optionalId(Map<String, dynamic> json, String key) =>
    json[key] == null ? null : positiveId(json, key);

int nonnegative(Map<String, dynamic> json, String key) {
  final value = requiredField<int>(json, key);
  if (value < 0) throw const AppFailure(AppStrings.invalidResponse);
  return value;
}

double? coordinate(Map<String, dynamic> json, String key, double limit) {
  if (json[key] == null) return null;
  final value = requiredField<num>(json, key).toDouble();
  if (!value.isFinite || value.abs() > limit) {
    throw const AppFailure(AppStrings.invalidResponse);
  }
  return value;
}

String? wallClock(Map<String, dynamic> json, String key) {
  final value = optionalText(json, key);
  if (value == null) return null;
  if (EventCalendar.parse(value) == null) {
    throw const AppFailure(AppStrings.invalidResponse);
  }
  return value.length == 16 ? '$value:00' : value;
}

EventDetail decodeEventDetail(Map<String, dynamic> json) {
  final type = requiredField<String>(json, 'type');
  final status = requiredField<String>(json, 'status');
  if (!const ['MEMORIAL', 'CLAN_MEETING', 'CLAN_ACTIVITY', 'OTHER']
          .contains(type) ||
      !const ['DRAFT', 'PUBLISHED', 'CANCELLED'].contains(status) ||
      json['timeZone'] != 'Asia/Ho_Chi_Minh') {
    throw const AppFailure(AppStrings.invalidResponse);
  }
  final summary = ClanEvent(
      id: positiveId(json, 'id'),
      clanId: positiveId(json, 'clanId'),
      name: requiredField<String>(json, 'name'),
      status: status,
      startTime: wallClock(json, 'startTime'));
  return EventDetail(
      summary: summary,
      version: nonnegative(json, 'version'),
      type: type,
      endTime: wallClock(json, 'endTime'),
      description: optionalText(json, 'description'),
      memberId: optionalId(json, 'relatedMemberId'),
      treeId: optionalId(json, 'relatedTreeId'),
      locationId: optionalId(json, 'locationId'),
      organizerId: optionalId(json, 'organizerId'),
      responsibleUserId: optionalId(json, 'responsibleUserId'),
      responsibleName: optionalText(json, 'responsibleName'));
}

Map<String, dynamic> encodeEvent(EventInput input) => {
      'name': input.name.trim(),
      'type': input.type,
      'description': input.description,
      'startTime': input.startTime,
      'endTime': input.endTime,
      'relatedMemberId': input.memberId,
      'locationId': input.locationId,
      'responsibleUserId': input.responsibleUserId,
    };

EventMember decodeEventMember(Map<String, dynamic> json) {
  final member = jsonObject(json['member']);
  return EventMember(
      positiveId(member, 'id'), requiredField<String>(member, 'fullName'),
      treeId: positiveId(json, 'treeId'),
      lifeStatus: requiredField<String>(member, 'lifeStatus'),
      archived: requiredField<bool>(member, 'archived'),
      subtitle: optionalText(json, 'treeName'));
}

EventOption decodeResponsible(Map<String, dynamic> json) {
  final id = positiveId(json, 'userId');
  final name = optionalText(json, 'fullName')?.trim();
  return EventOption(
      id, name == null || name.isEmpty ? AppStrings.optionId(id) : name);
}

EventPlace decodeEventPlace(Map<String, dynamic> json) {
  final address = ['address', 'commune', 'district', 'province']
      .map((key) => optionalText(json, key))
      .whereType<String>()
      .where((value) => value.trim().isNotEmpty)
      .join(', ');
  return EventPlace(positiveId(json, 'id'), requiredField<String>(json, 'name'),
      clanId: positiveId(json, 'clanId'),
      visibility: requiredField<String>(json, 'visibility'),
      address: address,
      streetAddress: optionalText(json, 'address'),
      commune: optionalText(json, 'commune'),
      district: optionalText(json, 'district'),
      province: optionalText(json, 'province'),
      description: optionalText(json, 'description'),
      type: optionalText(json, 'locationType') ?? 'OTHER',
      subtitle: address,
      latitude: coordinate(json, 'latitude', 90),
      longitude: coordinate(json, 'longitude', 180));
}

EventReminder decodeReminder(Map<String, dynamic> json) {
  final minutes = nonnegative(json, 'triggerBeforeMinutes');
  if (minutes > 43200 || json['channel'] != 'IN_APP') {
    throw const AppFailure(AppStrings.invalidResponse);
  }
  return EventReminder(
      id: positiveId(json, 'id'),
      eventId: positiveId(json, 'eventId'),
      name: requiredField<String>(json, 'name'),
      minutes: minutes,
      enabled: requiredField<bool>(json, 'enabled'),
      version: nonnegative(json, 'version'));
}

EventNotice decodeNotice(Map<String, dynamic> json) => EventNotice(
    id: positiveId(json, 'id'),
    eventId: positiveId(json, 'eventId'),
    title: requiredField<String>(json, 'title'),
    status: requiredField<String>(json, 'status'),
    createdAt: requiredField<String>(json, 'createdAt'));
