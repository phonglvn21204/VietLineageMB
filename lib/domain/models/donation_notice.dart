class DonationNotice {
  const DonationNotice({
    required this.id,
    required this.donationId,
    required this.kind,
    required this.title,
    required this.status,
    required this.createdAt,
  });

  final int id, donationId;
  final String kind, title, status, createdAt;
  bool get unread => status == 'SENT';
}
