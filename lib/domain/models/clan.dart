class Clan {
  const Clan({
    required this.id,
    required this.name,
    this.code,
    this.description,
  });

  final int id;
  final String name;
  final String? code;
  final String? description;
}
