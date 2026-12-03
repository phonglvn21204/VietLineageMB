class ClanEvent {
  const ClanEvent({required this.id, required this.clanId, required this.name,
    required this.status, this.startTime});
  final int id, clanId;
  final String name, status;
  final String? startTime;
}
