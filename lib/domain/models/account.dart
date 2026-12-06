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
}
