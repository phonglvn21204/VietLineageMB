import 'clan_event.dart';

class EventDetail {
  const EventDetail(
      {required this.summary,
      required this.version,
      required this.type,
      this.endTime,
      this.description,
      this.memberId,
      this.treeId,
      this.locationId,
      this.responsibleUserId,
      this.responsibleName,
      this.organizerId});
  final ClanEvent summary;
  final int version;
  final String type;
  final String? endTime, description, responsibleName;
  final int? memberId, treeId, locationId, responsibleUserId, organizerId;
  int get id => summary.id;
  int get clanId => summary.clanId;
  String get name => summary.name;
  String get status => summary.status;
  String? get startTime => summary.startTime;
}

class EventInput {
  const EventInput(
      {required this.name,
      required this.type,
      this.description,
      this.startTime,
      this.endTime,
      this.memberId,
      this.locationId,
      this.responsibleUserId});
  final String name, type;
  final String? description, startTime, endTime;
  final int? memberId, locationId, responsibleUserId;
}
