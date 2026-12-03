class Account {
  const Account({required this.id, required this.email, required this.fullName,
    required this.emailVerified, required this.phoneVerified});
  final int id;
  final String email, fullName;
  final bool emailVerified, phoneVerified;
}
