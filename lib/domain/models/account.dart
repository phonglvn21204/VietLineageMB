class Account {
  const Account({
    required this.id,
    required this.email,
    required this.fullName,
    required this.emailVerified,
    required this.phoneVerified,
    this.phone,
    this.avatarUrl,
  });

  final int id;
  final String email;
  final String fullName;
  final bool emailVerified;
  final bool phoneVerified;
  final String? phone;
  final String? avatarUrl;

  Account copyWith({
    String? fullName,
    bool? emailVerified,
    bool? phoneVerified,
    String? phone,
    String? avatarUrl,
    bool clearAvatar = false,
  }) =>
      Account(
        id: id,
        email: email,
        fullName: fullName ?? this.fullName,
        emailVerified: emailVerified ?? this.emailVerified,
        phoneVerified: phoneVerified ?? this.phoneVerified,
        phone: phone ?? this.phone,
        avatarUrl: clearAvatar ? null : (avatarUrl ?? this.avatarUrl),
      );
}
