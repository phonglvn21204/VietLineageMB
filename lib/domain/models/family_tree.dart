class FamilyTree {
  const FamilyTree({required this.id, required this.clanId,
    required this.name, this.description});
  final int id, clanId;
  final String name;
  final String? description;
}
