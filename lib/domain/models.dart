class TokenPair {
  const TokenPair(this.accessToken, this.refreshToken);
  final String accessToken;
  final String refreshToken;

  factory TokenPair.fromJson(Map<String, dynamic> json) {
    final access = json['accessToken'] as String;
    final refresh = json['refreshToken'] as String;
    if (access.isEmpty || refresh.isEmpty) {
      throw const FormatException('Missing token');
    }
    return TokenPair(access, refresh);
  }

  Map<String, String> toJson() => {
    'accessToken': accessToken, 'refreshToken': refreshToken,
  };
}

class Account {
  const Account({required this.id, required this.email, required this.fullName,
    required this.emailVerified, required this.phoneVerified});
  final int id;
  final String email, fullName;
  final bool emailVerified, phoneVerified;
}

class Clan {
  const Clan({required this.id, required this.name, this.description});
  final int id;
  final String name;
  final String? description;
}

class FamilyTree {
  const FamilyTree({required this.id, required this.clanId,
    required this.name, this.description});
  final int id, clanId;
  final String name;
  final String? description;
}

class ClanEvent {
  const ClanEvent({required this.id, required this.clanId, required this.name,
    required this.status, this.startTime});
  final int id, clanId;
  final String name, status;
  final String? startTime;
}

class PageData<T> {
  const PageData(this.items, {required this.last});
  final List<T> items;
  final bool last;
}
