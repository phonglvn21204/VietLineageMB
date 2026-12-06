class ClanInvitation {
  const ClanInvitation({
    required this.id,
    required this.clanId,
    required this.inviteeEmail,
    required this.inviteCode,
    required this.status,
    this.inviterId,
    this.inviteeId,
    this.expiredAt,
  });

  final int id;
  final int clanId;
  final int? inviterId;
  final String inviteeEmail;
  final int? inviteeId;
  final String inviteCode;
  final String status;
  final DateTime? expiredAt;

  bool get isPending => status == 'PENDING';
}

class ResetOtpSession {
  const ResetOtpSession({
    required this.resetToken,
    required this.expiresIn,
  });

  final String resetToken;
  final int expiresIn;
}

class GoogleAuthOutcome {
  const GoogleAuthOutcome.signedIn(this.account) : linkRequired = false;
  const GoogleAuthOutcome.linkRequired()
      : account = null,
        linkRequired = true;

  final Object? account;
  final bool linkRequired;
}
