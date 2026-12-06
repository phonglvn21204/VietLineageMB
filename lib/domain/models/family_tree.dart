class FamilyTree {
  const FamilyTree(
      {required this.id,
      required this.clanId,
      required this.name,
      this.description,
      this.kinshipVocabulary,
      this.kinshipJuniorAddress});
  final int id, clanId;
  final String name;
  final String? description;

  /// The tree's own way of addressing relatives (BE `KinshipVocabulary`:
  /// NORTHERN, CENTRAL, SOUTHERN; `KinshipJuniorAddress`: CHAU, CON).
  final String? kinshipVocabulary, kinshipJuniorAddress;
}
