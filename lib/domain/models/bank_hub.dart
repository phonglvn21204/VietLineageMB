class BankHubStatus {
  const BankHubStatus(
      {required this.enabled,
      required this.environment,
      required this.version,
      required this.state,
      required this.authorizationRequired,
      this.pendingUntil});
  final bool enabled, authorizationRequired;
  final String environment, state;
  final int version;
  final DateTime? pendingUntil;
}

class BankHubAccount {
  const BankHubAccount(
      {required this.id,
      required this.version,
      required this.bankCode,
      required this.maskedAccountNumber,
      required this.holderName,
      required this.state,
      required this.authorizedByCurrentOwner,
      this.fundAccountId});
  final int id, version;
  final int? fundAccountId;
  final String bankCode, maskedAccountNumber, holderName, state;
  final bool authorizedByCurrentOwner;
}

enum BankLinkPurpose {
  link('LINK_BANK_ACCOUNT'),
  unlink('UNLINK_BANK_ACCOUNT'),
  reactivate('REACTIVATE_BANK_ACCOUNT');

  const BankLinkPurpose(this.wire);
  final String wire;
}

class BankHostedLink {
  const BankHostedLink(
      {required this.connectionVersion,
      required this.purpose,
      required this.url,
      required this.expiresAt});
  final int connectionVersion;
  final BankLinkPurpose purpose;
  final Uri url;
  final DateTime expiresAt;
}
