class SubscriptionPlan {
  const SubscriptionPlan(
      {required this.code,
      required this.name,
      this.description,
      required this.price,
      required this.currency,
      required this.days,
      required this.maxTrees,
      required this.maxMembers,
      required this.maxRetro,
      required this.version});
  final String code, name, currency;
  final String? description;
  final num price;
  final int days, maxTrees, maxMembers, maxRetro, version;
}

class ClanSubscription {
  const ClanSubscription(
      {required this.clanId,
      required this.planCode,
      required this.maxTrees,
      required this.maxMembers,
      this.periodId,
      this.startsAt,
      this.endsAt,
      this.paidThrough,
      this.cancelledAt});
  final int clanId, maxTrees, maxMembers;
  final int? periodId;
  final String planCode;
  final DateTime? startsAt, endsAt, paidThrough, cancelledAt;
  bool get free => planCode == 'FREE';
}

class SubscriptionUsage {
  const SubscriptionUsage(
      {required this.current,
      required this.trees,
      required this.members,
      this.retroLimit,
      this.retroConsumed,
      this.retroReserved,
      this.retroRemaining});
  final ClanSubscription current;
  final int trees, members;
  final int? retroLimit, retroConsumed, retroReserved, retroRemaining;
}

class SubscriptionTransfer {
  const SubscriptionTransfer(
      {required this.environment,
      required this.bank,
      required this.account,
      required this.holder,
      required this.amount,
      required this.content,
      this.qr});
  final String environment, bank, account, holder, content;
  final num amount;
  final Uri? qr;
}

class SubscriptionOrder {
  const SubscriptionOrder(
      {required this.id,
      required this.clanId,
      required this.code,
      required this.planCode,
      required this.amount,
      required this.currency,
      required this.state,
      required this.version,
      required this.expiresAt,
      this.paymentUrl,
      this.transfer});
  final int id, clanId, version;
  final String code, planCode, currency, state;
  final num amount;
  final DateTime expiresAt;
  final Uri? paymentUrl;
  final SubscriptionTransfer? transfer;
  bool get pending => state == 'PENDING';
  bool get payable => pending && expiresAt.isAfter(DateTime.now());
}

double subscriptionRatio(int used, int limit) =>
    limit == 0 ? (used > 0 ? 1.0 : 0.0) : (used / limit).clamp(0, 1).toDouble();

Uri? subscriptionCheckoutUri(String? raw,
    {String allowedOrigins =
        const String.fromEnvironment('PAYMENT_ALLOWED_ORIGINS')}) {
  final uri = Uri.tryParse(raw ?? '');
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasFragment) {
    return null;
  }
  final allowed = {
    'https://sandbox.vnpayment.vn',
    ...allowedOrigins.split(',').map((v) => v.trim())
  };
  return allowed.contains(uri.origin) ? uri : null;
}

Uri? subscriptionQrUri(String? raw) {
  final uri = Uri.tryParse(raw ?? '');
  return uri != null &&
          uri.scheme == 'https' &&
          uri.host == 'vietqr.app' &&
          uri.port == 443 &&
          uri.userInfo.isEmpty &&
          !uri.hasFragment
      ? uri
      : null;
}
