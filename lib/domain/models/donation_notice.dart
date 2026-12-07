class DonationNotice {
  const DonationNotice({
    required this.id,
    required this.donationId,
    required this.kind,
    required this.title,
    required this.status,
    required this.createdAt,
    this.clanId,
    this.campaignId,
    this.refundRequestId,
    this.issueId,
  });

  final int id;
  final int? donationId, clanId, campaignId, refundRequestId, issueId;
  bool get campaignOpened => kind == 'CAMPAIGN_OPENED';
  final String kind, title, status, createdAt;
  bool get unread => status == 'SENT';
}
