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
