/// Public website projection only; intentionally has no clanId, version, or internal references.
class GuestEvent {
  const GuestEvent(
      {required this.id,
      required this.name,
      required this.type,
      this.description,
      this.startTime,
      this.endTime});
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
  static bool valid(String value) =>
      value.length >= 3 &&
      value.length <= 63 &&
      RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(value) &&
      !const ['admin', 'api', 'access', 'content', 'me', 'posts']
          .contains(value);

  static String? fromLink(String value) {
    final raw = value.trim();
    if (valid(raw)) return raw;
    final uri = Uri.tryParse(raw);
    if (uri == null ||
        (uri.hasScheme && !['http', 'https'].contains(uri.scheme))) {
      return null;
    }
    final parts = uri.pathSegments;
    if (parts.length == 2 && parts.first == 'families' && valid(parts[1])) {
      return parts[1];
    }
    return null;
  }
}

class GuestInvitation {
  const GuestInvitation(this.slug, {this.code});
  final String slug;
  final String? code;

  static GuestInvitation? parse(String input, {String separateCode = ''}) {
    final raw = input.trim();
    final direct = GuestWebsiteSlug.fromLink(raw);
    final urls = RegExp(r'https?://[^\s<>“”"]+')
        .allMatches(raw)
        .map((match) => GuestWebsiteSlug.fromLink(match.group(0)!))
        .whereType<String>()
        .toSet();
    final slug = direct ?? (urls.length == 1 ? urls.single : null);
    if (slug == null || urls.length > 1) return null;
    final labels = RegExp(r'^\s*Mã truy cập:\s*(\S+)\s*$', multiLine: true)
        .allMatches(raw)
        .map((match) => match.group(1)!)
        .toSet();
    if (labels.length > 1) return null;
    final embedded = labels.isEmpty ? null : labels.single;
    final manual = separateCode.trim();
    if (manual.isNotEmpty && embedded != null && manual != embedded) {
      return null;
    }
    final code = manual.isNotEmpty ? manual : embedded;
    if (code != null && !RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(code)) {
      return null;
    }
    return GuestInvitation(slug, code: code);
  }
}
