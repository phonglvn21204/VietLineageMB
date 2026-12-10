import '../models/branch_graph.dart';
import '../models/family_graph.dart';

typedef MemberGraphPages = ({int? branchId, List<BranchGraphSlice> pages});

class BranchGraphProjection {
  BranchGraphProjection(
    List<BranchGraphSlice> roots,
    Map<int, BranchGraphSlice> expansions,
    Map<BranchMemberKey, MemberGraphPages> memberPages,
  ) {
    final nodes = <int, FamilyGraphNode>{};
    final edges = <int, FamilyGraphEdge>{};
    final visibleMarkers = <int, FamilyBranchMarker>{};
    final pending = [
      for (final slice in roots) (slice: slice, branchId: null as int?),
    ];
    final unplacedPages = memberPages.entries.toList();
    final overview = roots.first.graph;
    var limited = false;
    var hasMore = false;
    for (var index = 0; index < pending.length; index++) {
      final item = pending[index];
      final slice = item.slice;
      for (final node in slice.graph.nodes) {
        nodes[node.id] = node;
        memberSources.putIfAbsent(node.id, () => item.branchId);
      }
      for (final edge in slice.graph.edges) {
        edges[edge.id] = edge;
      }
      for (final marker in slice.markers) {
        if (marker.expandable || !visibleMarkers.containsKey(marker.id)) {
          visibleMarkers[marker.id] = marker;
        }
        final expansion = expansions[marker.id];
        if (expansion != null && openBranchIds.add(marker.id)) {
          pending.add((slice: expansion, branchId: marker.id));
        }
      }
      for (final cursor in slice.continuations.entries) {
        continuations.putIfAbsent(cursor.key, () => cursor.value);
      }
      // Keep a member page only while its source member and owning expansion are
      // visible, so closing a branch also removes its separately loaded people.
      unplacedPages.removeWhere((entry) {
        final owner = entry.value.branchId;
        if (!nodes.containsKey(entry.key.memberId) ||
            (owner != null && !openBranchIds.contains(owner))) {
          return false;
        }
        visibleMemberPages.add(entry.key);
        pending.addAll(
            entry.value.pages.map((page) => (slice: page, branchId: owner)));
        return true;
      });
      limited = limited || slice.graph.limitReached;
      hasMore = hasMore || slice.graph.hasMore;
    }
    for (final key in visibleMemberPages) {
      final cursor =
          memberPages[key]!.pages.last.expansion!.nextAfterRelationshipId;
      if (cursor == null) {
        continuations.remove(key);
      } else {
        continuations[key] = cursor;
      }
    }
    // An overview can reach a child of a closed branch through the child's
    // other parent. Hide those descendants even if both edges were returned.
    final children = <int, Set<int>>{};
    for (final edge in edges.values.where((edge) => edge.isParentChild)) {
      children.putIfAbsent(edge.fromMemberId, () => {}).add(edge.toMemberId);
    }
    final hidden = <int>{};
    final toHide = <int>[];
    for (final marker in visibleMarkers.values.toList()) {
      if (openBranchIds.contains(marker.id)) continue;
      final direct = children[marker.rootMemberId];
      if (direct == null || direct.isEmpty) continue;
      toHide.addAll(direct);
      if (!marker.expandable) {
        visibleMarkers[marker.id] = FamilyBranchMarker(
          id: marker.id,
          name: marker.name,
          rootMemberId: marker.rootMemberId,
          expandable: true,
        );
      }
    }
    for (var index = 0; index < toHide.length; index++) {
      final id = toHide[index];
      if (hidden.add(id)) toHide.addAll(children[id] ?? const {});
    }
    for (final id in hidden) {
      nodes.remove(id);
      memberSources.remove(id);
    }
    visibleMarkers
        .removeWhere((_, marker) => hidden.contains(marker.rootMemberId));
    openBranchIds.removeWhere((id) => !visibleMarkers.containsKey(id));
    visibleMemberPages.removeWhere((key) => hidden.contains(key.memberId));
    continuations.removeWhere((key, _) => hidden.contains(key.memberId));
    markers = List.unmodifiable(visibleMarkers.values);
    graph = FamilyGraph(
      treeId: overview.treeId,
      version: overview.version,
      direction: overview.direction,
      depth: overview.depth,
      nodes: List.unmodifiable(nodes.values),
      edges: List.unmodifiable(
        edges.values.where(
          (edge) =>
              nodes.containsKey(edge.fromMemberId) &&
              nodes.containsKey(edge.toMemberId),
        ),
      ),
      limitReached: limited,
      hasMore: hasMore,
      completeness: limited ? 'LIMIT_REACHED' : 'SCOPE_COMPLETE',
    );
  }

  late final FamilyGraph graph;
  late final List<FamilyBranchMarker> markers;
  final Set<int> openBranchIds = {};
  final Set<BranchMemberKey> visibleMemberPages = {};
  final Map<int, int?> memberSources = {};
  final Map<BranchMemberKey, int> continuations = {};
}
