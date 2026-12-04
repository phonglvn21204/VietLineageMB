class EventReminder {
  const EventReminder({required this.id, required this.eventId, required this.name,
    required this.minutes, required this.enabled, required this.version});
  final int id, eventId, minutes, version;
  final String name;
  final bool enabled;
}

class EventNotice {
  const EventNotice({required this.id, required this.eventId, required this.title,
    required this.status, required this.createdAt});
  final int id, eventId;
  final String title, status, createdAt;
}
