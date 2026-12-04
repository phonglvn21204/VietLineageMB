/// Public website projection only; intentionally has no clanId, version, or internal references.
class GuestEvent {
  const GuestEvent({required this.id, required this.name, required this.type,
    this.description, this.startTime, this.endTime});
  final int id;
  final String name, type;
  final String? description, startTime, endTime;
}

class WebsiteGrant {
  const WebsiteGrant(this.token, this.expiresAt);
  final String token;
  final DateTime expiresAt;
  bool get expired => !expiresAt.isAfter(DateTime.now().toUtc());
}

abstract final class GuestWebsiteSlug {
  static bool valid(String value) => value.length >= 3 && value.length <= 63 &&
    RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(value) &&
    !const ['admin', 'api', 'access', 'content', 'me', 'posts'].contains(value);

  static String? fromLink(String value) {
    final raw = value.trim();
    if (valid(raw)) return raw;
    final uri = Uri.tryParse(raw);
    if (uri == null || (uri.hasScheme && !['http', 'https'].contains(uri.scheme))) {
      return null;
    }
    final parts = uri.pathSegments;
    if (parts.length == 2 && parts.first == 'families' && valid(parts[1])) {
      return parts[1];
    }
    return null;
  }
}
