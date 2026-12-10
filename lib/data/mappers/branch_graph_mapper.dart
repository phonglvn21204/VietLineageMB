import '../../domain/models/branch_graph.dart';
import 'genealogy_mapper.dart';
import 'json_reader.dart';

int? _cursor(Object? raw) {
  if (raw == null) return null;
  if (raw is! int || raw < 0) throw const FormatException();
  return raw;
}

BranchGraphSlice decodeBranchGraph(Object? data) {
  final json = jsonObject(data);
  final graphJson = jsonObject(json['graph']);
  if (requiredField<int>(graphJson, 'version') < 0) {
    throw const FormatException();
  }
  final graph = decodeFamilyGraph(graphJson);
  final nodeIds = graph.nodes.map((node) => node.id).toSet();
  final markers = requiredField<List<dynamic>>(json, 'branches').map((entry) {
    final marker = jsonObject(entry);
    final rootMemberId = positiveId(marker, 'rootMemberId');
    if (!nodeIds.contains(rootMemberId)) {
      throw const FormatException();
    }
    return FamilyBranchMarker(
      id: positiveId(marker, 'branchId'),
      name: requiredField<String>(marker, 'name'),
      rootMemberId: rootMemberId,
      expandable: requiredField<bool>(marker, 'expandable'),
    );
  });
  final nextRoot = json['nextRootAfterId'];
  if (nextRoot != null && (nextRoot is! int || nextRoot <= 0)) {
    throw const FormatException();
  }
  final continuations = <BranchMemberKey, int>{};
  final continuationRows = json['continuations'] == null
      ? const []
      : requiredField<List<dynamic>>(json, 'continuations');
  for (final value in continuationRows) {
    final row = jsonObject(value);
    final memberId = positiveId(row, 'memberId');
    if (!nodeIds.contains(memberId)) throw const FormatException();
    final children = _cursor(row['childrenAfterRelationshipId']);
    final partners = _cursor(row['partnersAfterRelationshipId']);
    if (children != null) {
      continuations[(memberId: memberId, kind: BranchExpansionKind.children)] =
          children;
    }
    if (partners != null) {
      continuations[(memberId: memberId, kind: BranchExpansionKind.partners)] =
          partners;
    }
  }
  BranchMemberExpansion? expansion;
  if (json['expansion'] != null) {
    final row = jsonObject(json['expansion']);
    final memberId = positiveId(row, 'memberId');
    final kind = switch (row['kind']) {
      'CHILDREN' => BranchExpansionKind.children,
      'PARTNERS' => BranchExpansionKind.partners,
      _ => throw const FormatException(),
    };
    final after = _cursor(row['afterRelationshipId']);
    final next = _cursor(row['nextAfterRelationshipId']);
    if (after == null ||
        (next != null && next <= after) ||
        !nodeIds.contains(memberId)) {
      throw const FormatException();
    }
    expansion = BranchMemberExpansion(
      key: (memberId: memberId, kind: kind),
      afterRelationshipId: after,
      nextAfterRelationshipId: next,
    );
  }
  return BranchGraphSlice(
    graph: graph,
    markers: List.unmodifiable(markers),
    branchId: json['branchId'] == null ? null : positiveId(json, 'branchId'),
    nextRootAfterId: nextRoot as int?,
    continuations: Map.unmodifiable(continuations),
    expansion: expansion,
  );
}
