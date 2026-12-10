import 'family_graph.dart';

enum BranchExpansionKind {
  children('CHILDREN'),
  partners('PARTNERS');

  const BranchExpansionKind(this.apiValue);
  final String apiValue;
}

typedef BranchMemberKey = ({int memberId, BranchExpansionKind kind});

class BranchMemberExpansion {
  const BranchMemberExpansion({
    required this.key,
    required this.afterRelationshipId,
    this.nextAfterRelationshipId,
  });

  final BranchMemberKey key;
  final int afterRelationshipId;
  final int? nextAfterRelationshipId;
}

class FamilyBranchMarker {
  const FamilyBranchMarker({
    required this.id,
    required this.name,
    required this.rootMemberId,
    required this.expandable,
  });

  final int id;
  final String name;
  final int rootMemberId;
  final bool expandable;
}

class BranchGraphSlice {
  const BranchGraphSlice({
    required this.graph,
    required this.markers,
    this.branchId,
    this.nextRootAfterId,
    this.continuations = const {},
    this.expansion,
  });

  final FamilyGraph graph;
  final List<FamilyBranchMarker> markers;
  final int? branchId;
  final int? nextRootAfterId;
  final Map<BranchMemberKey, int> continuations;
  final BranchMemberExpansion? expansion;
}
