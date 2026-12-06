import 'dart:math' as math;

import '../models/family_graph.dart';

class LayoutPoint {
  const LayoutPoint(this.x, this.y);
  final double x;
  final double y;
}

class LayoutNode {
  const LayoutNode({
    required this.node,
    required this.generation,
    required this.depth,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.numberedGeneration,
    this.householdLead = false,
  });

  final FamilyGraphNode node;

  /// Visual row generation (1-based) for directory grouping and fallback.
  final int generation;

  /// Zero-based visual row index on the diagram.
  final int depth;

  /// Founder-based "Đời thứ N" when this person belongs to the main lineage;
  /// null for unnumbered external branches (e.g. an in-law's parents).
  final int? numberedGeneration;

  final double x;
  final double y;
  final double width;
  final double height;
  final bool householdLead;

  double get centerX => x + width / 2;
  double get centerY => y + height / 2;
  double get bottomY => y + height;
  double get rightX => x + width;
}

enum ReferenceRelation { spouse, coparent, parent, other }

/// A secondary dashed reference card for someone whose full card lives in
/// another household (e.g. a married daughter shown in her parents' branch),
/// preventing messy long-range crossing lines across the tree.
class LayoutReference {
  const LayoutReference({
    required this.key,
    required this.node,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.depth,
    required this.relation,
    this.via,
  });

  final String key;
  final FamilyGraphNode node;
  final double x;
  final double y;
  final double width;
  final double height;
  final int depth;
  final FamilyGraphNode? via;
  final ReferenceRelation relation;

  double get centerX => x + width / 2;
  double get centerY => y + height / 2;
}

class SpouseConnector {
  const SpouseConnector({
    required this.edgeId,
    required this.fromMemberId,
    required this.toMemberId,
    required this.from,
    required this.to,
    required this.isEnded,
    this.heart,
    this.archTopY,
  });

  final int edgeId;
  final int fromMemberId;
  final int toMemberId;
  final LayoutPoint from;
  final LayoutPoint to;
  final bool isEnded;

  /// Heart midpoint when partners sit adjacent on the same row.
  final LayoutPoint? heart;

  /// When partners are not adjacent, draw a clean arch above the row at this Y.
  final double? archTopY;
}

/// Two parents of a shared child who are not recorded as married.
class CoParentConnector {
  const CoParentConnector({
    required this.leftMemberId,
    required this.rightMemberId,
    required this.from,
    required this.to,
    required this.ring,
  });

  final int leftMemberId;
  final int rightMemberId;
  final LayoutPoint from;
  final LayoutPoint to;
  final LayoutPoint ring;
}

class FamilyDropConnector {
  const FamilyDropConnector({
    required this.childId,
    required this.x,
    required this.topY,
    required this.isAdoptive,
    required this.isReference,
  });

  final int childId;
  final double x;
  final double topY;
  final bool isAdoptive;
  final bool isReference;
}

/// Unified connector geometry for one parent union -> sibling bus -> child drops.
class FamilyLineConnector {
  const FamilyLineConnector({
    required this.id,
    required this.parentIds,
    required this.childIds,
    required this.stems,
    required this.busFromX,
    required this.busToX,
    required this.busY,
    required this.drops,
  });

  final String id;
  final List<int> parentIds;
  final List<int> childIds;
  final List<LayoutPoint> stems;
  final double busFromX;
  final double busToX;
  final double busY;
  final List<FamilyDropConnector> drops;
}

class ParentChildConnector {
  const ParentChildConnector({
    required this.edgeId,
    required this.points,
    required this.isAdoptive,
  });

  final int edgeId;
  final List<LayoutPoint> points;
  final bool isAdoptive;
}

class GenerationGroup {
  const GenerationGroup({
    required this.generation,
    required this.nodes,
  });

  final int generation;
  final List<LayoutNode> nodes;
}

class TreeLayoutResult {
  const TreeLayoutResult({
    required this.width,
    required this.height,
    required this.nodes,
    required this.generations,
    required this.spouseConnectors,
    required this.parentChildConnectors,
    this.references = const [],
    this.coParentConnectors = const [],
    this.familyLines = const [],
    this.focusNode,
    this.initialTargetCenter,
  });

  final double width;
  final double height;
  final List<LayoutNode> nodes;
  final List<LayoutReference> references;
  final List<GenerationGroup> generations;
  final List<SpouseConnector> spouseConnectors;
  final List<CoParentConnector> coParentConnectors;
  final List<FamilyLineConnector> familyLines;
  final List<ParentChildConnector> parentChildConnectors;
  final LayoutNode? focusNode;

  /// Best center point when opening the diagram without a focused member
  /// (centered cleanly on the founding couple/household).
  final LayoutPoint? initialTargetCenter;

  LayoutNode? nodeById(int id) {
    for (final item in nodes) {
      if (item.node.id == id) {
        return item;
      }
    }
    return null;
  }
}

/// Deterministic pure-Dart top-down household contour genealogy layout engine,
/// matching the Web Stitch family tree (`family-layout.ts` & `generations.ts`):
///
/// - Partners sit side by side joined by a double gold line & heart; unmarried
///   co-parents sit beside each other joined by a dotted line & ring.
/// - Every union's children are centered symmetrically under their parents'
///   midpoint, packed generation-by-generation with contours so subtrees never
///   overlap and sibling buses stay crisp, aligned, and crossing-free.
/// - A person who also belongs to a second family (e.g. a married daughter
///   whose parents are also on the tree) appears as a dashed reference card in
///   their birth family instead of dragging a line across the entire diagram.
abstract final class TreeLayoutEngine {
  static const double nodeWidth = 204.0;
  static const double nodeHeight = 104.0;
  static const double coupleGap = 36.0;
  static const double siblingGap = 40.0;
  static const double unionGap = 72.0;
  static const double rootGap = 110.0;
  static const double generationGap = 92.0;
  static const double canvasPadding = 44.0;
  static const double _busStep = 12.0;
  static const double _lineGap = 28.0;
  static const double _step = nodeWidth + coupleGap;

  static TreeLayoutResult layout(FamilyGraph graph) {
    if (graph.nodes.isEmpty) {
      return const TreeLayoutResult(
        width: 320,
        height: 240,
        nodes: [],
        generations: [],
        spouseConnectors: [],
        parentChildConnectors: [],
      );
    }

    final byId = <int, FamilyGraphNode>{
      for (final node in graph.nodes) node.id: node,
    };
    bool isValidEdge(FamilyGraphEdge edge) =>
        edge.fromMemberId != edge.toMemberId &&
        byId.containsKey(edge.fromMemberId) &&
        byId.containsKey(edge.toMemberId);

    final partnerEdges = <FamilyGraphEdge>[
      for (final edge in graph.edges)
        if (edge.isPartnership && isValidEdge(edge)) edge,
    ];
    final parentEdges = <FamilyGraphEdge>[
      for (final edge in graph.edges)
        if (edge.isParentChild && isValidEdge(edge)) edge,
    ];

    final parentsOf = <int, List<FamilyGraphEdge>>{};
    final childEdgesOf = <int, List<FamilyGraphEdge>>{};
    for (final edge in parentEdges) {
      parentsOf
          .putIfAbsent(edge.toMemberId, () => <FamilyGraphEdge>[])
          .add(edge);
      childEdgesOf
          .putIfAbsent(edge.fromMemberId, () => <FamilyGraphEdge>[])
          .add(edge);
    }
    bool hasParents(int id) => parentsOf.containsKey(id);

    // 1. Build households (union-find on married partners + lone co-parents).
    final ufRoot = <int, int>{for (final n in graph.nodes) n.id: n.id};
    final ufSize = <int, int>{for (final n in graph.nodes) n.id: 1};

    int find(int id) {
      var cur = id;
      while (ufRoot[cur] != cur) {
        cur = ufRoot[cur]!;
      }
      return cur;
    }

    void union(int a, int b) {
      final x = find(a);
      final y = find(b);
      if (x == y) return;
      final keep = x < y ? x : y;
      final drop = x < y ? y : x;
      ufRoot[drop] = keep;
      ufSize[keep] = ufSize[keep]! + ufSize[drop]!;
    }

    final links = <int, List<_PartnerLinkInfo>>{};
    void addLink(int a, int b, bool married, bool ended, int edgeId) {
      links.putIfAbsent(a, () => <_PartnerLinkInfo>[]).add(
            _PartnerLinkInfo(
              other: b,
              married: married,
              ended: ended,
              edgeId: edgeId,
            ),
          );
      links.putIfAbsent(b, () => <_PartnerLinkInfo>[]).add(
            _PartnerLinkInfo(
              other: a,
              married: married,
              ended: ended,
              edgeId: edgeId,
            ),
          );
    }

    for (final edge in partnerEdges) {
      union(edge.fromMemberId, edge.toMemberId);
      addLink(
        edge.fromMemberId,
        edge.toMemberId,
        true,
        edge.isPartnershipEnded,
        edge.id,
      );
    }

    final childrenSorted = parentsOf.keys.toList()..sort();
    for (final childId in childrenSorted) {
      final parentIds = <int>{
        for (final e in parentsOf[childId]!) e.fromMemberId,
      }.toList();
      if (parentIds.length != 2) continue;
      final a = parentIds[0];
      final b = parentIds[1];
      if (find(a) == find(b)) continue;
      final aLone = ufSize[find(a)] == 1;
      final bLone = ufSize[find(b)] == 1;
      if (!aLone && !bLone) continue;
      union(a, b);
      addLink(a, b, false, false, 0x7fffffff);
    }

    final memberGroups = <int, List<int>>{};
    for (final node in graph.nodes) {
      final key = find(node.id);
      memberGroups.putIfAbsent(key, () => <int>[]).add(node.id);
    }

    // 2. Order members within each household left -> right.
    int compareRank(int a, int b) {
      final na = byId[a];
      final nb = byId[b];
      final pa = hasParents(a) ? 0 : 1;
      final pb = hasParents(b) ? 0 : 1;
      if (pa != pb) return pa.compareTo(pb);
      final ga = na?.gender == 'MALE' ? 0 : 1;
      final gb = nb?.gender == 'MALE' ? 0 : 1;
      if (ga != gb) return ga.compareTo(gb);
      final ba = _birthKey(na);
      final bb = _birthKey(nb);
      if (ba != bb) return ba.compareTo(bb);
      return a.compareTo(b);
    }

    List<_PartnerLinkInfo> linksIn(int id, Set<int> ids) => [
          for (final l in links[id] ?? const <_PartnerLinkInfo>[])
            if (ids.contains(l.other)) l,
        ];

    int chronological(_PartnerLinkInfo a, _PartnerLinkInfo b) {
      if (a.married != b.married) return a.married ? -1 : 1;
      if (a.edgeId != b.edgeId) return a.edgeId.compareTo(b.edgeId);
      return a.other.compareTo(b.other);
    }

    List<int> orderHousehold(List<int> ids) {
      if (ids.length <= 1) return List<int>.from(ids);
      if (ids.length == 2) {
        final pair = List<int>.from(ids)..sort(compareRank);
        return pair;
      }
      final set = ids.toSet();
      int degree(int id) => linksIn(id, set).map((l) => l.other).toSet().length;
      final byHub = List<int>.from(ids)
        ..sort((a, b) {
          final d = degree(b).compareTo(degree(a));
          return d != 0 ? d : compareRank(a, b);
        });
      final hub = byHub.first;

      final aroundByOther = <int, _PartnerLinkInfo>{};
      for (final l in linksIn(hub, set)) {
        aroundByOther.putIfAbsent(l.other, () => l);
      }
      final around = aroundByOther.values.toList()..sort(chronological);
      final marriages = [
        for (final l in around)
          if (l.married) l.other,
      ];
      final others = [
        for (final l in around)
          if (!l.married) l.other,
      ];

      final left = <int>[];
      final right = <int>[];
      if (marriages.length <= 1) {
        right.addAll(marriages);
        for (var i = 0; i < others.length; i++) {
          (i.isEven ? left : right).add(others[i]);
        }
      } else {
        for (var i = 0; i < marriages.length; i++) {
          (i.isEven ? left : right).add(marriages[i]);
        }
        for (var i = 0; i < others.length; i++) {
          ((marriages.length + i).isEven ? left : right).add(others[i]);
        }
      }

      final placed = <int>{hub, ...around.map((l) => l.other)};
      void extend(List<int> side) {
        var frontier = List<int>.from(side);
        while (frontier.isNotEmpty) {
          final next = <int>[];
          for (final id in frontier) {
            final sorted = linksIn(id, set)..sort(chronological);
            for (final l in sorted) {
              if (placed.add(l.other)) {
                side.add(l.other);
                next.add(l.other);
              }
            }
          }
          frontier = next;
        }
      }

      extend(right);
      extend(left);
      final rest = [
        for (final id in ids)
          if (!placed.contains(id)) id,
      ]..sort(compareRank);
      return [...left.reversed, hub, ...right, ...rest];
    }

    final households = <int, _Household>{};
    final householdOf = <int, _Household>{};
    for (final entry in memberGroups.entries) {
      final hh =
          _Household(key: entry.key, members: orderHousehold(entry.value));
      households[entry.key] = hh;
      for (final id in entry.value) {
        householdOf[id] = hh;
      }
    }
    final householdList = households.values.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    // 3. Hang each household under one primary parent household.
    int edgeOrder(FamilyGraphEdge edge) =>
        (edge.kind != null && edge.kind != 'BIOLOGICAL' ? 3 : 0) +
        (edge.role == 'FATHER'
            ? 0
            : edge.role == 'MOTHER'
                ? 1
                : 2);

    FamilyGraphEdge? preferredParent(int id, {_Household? except}) {
      final list = [
        for (final edge in parentsOf[id] ?? const <FamilyGraphEdge>[])
          if (except == null || householdOf[edge.fromMemberId] != except) edge,
      ]..sort((a, b) {
          final o = edgeOrder(a).compareTo(edgeOrder(b));
          return o != 0 ? o : a.id.compareTo(b.id);
        });
      return list.isEmpty ? null : list.first;
    }

    final descendantCount = <int, int>{};
    int descendants(int id) {
      final cached = descendantCount[id];
      if (cached != null) return cached;
      final seen = <int>{};
      final queue = <int>[id];
      while (queue.isNotEmpty) {
        final cur = queue.removeLast();
        for (final edge in childEdgesOf[cur] ?? const <FamilyGraphEdge>[]) {
          if (seen.add(edge.toMemberId)) {
            queue.add(edge.toMemberId);
          }
        }
      }
      descendantCount[id] = seen.length;
      return seen.length;
    }

    int lineageSize(int parentId) {
      var top = parentId;
      final seen = <int>{top};
      var edge = preferredParent(top);
      while (edge != null && !seen.contains(edge.fromMemberId)) {
        top = edge.fromMemberId;
        seen.add(top);
        edge = preferredParent(top);
      }
      return descendants(top);
    }

    bool descends(_Household? from, _Household target) {
      var cursor = from;
      while (cursor != null) {
        if (cursor == target) return true;
        cursor = cursor.parent;
      }
      return false;
    }

    for (final hh in householdList) {
      final candidates = <({int id, FamilyGraphEdge edge, int size})>[];
      for (final id in hh.members) {
        final edge = preferredParent(id, except: hh);
        if (edge != null) {
          candidates.add((
            id: id,
            edge: edge,
            size: lineageSize(edge.fromMemberId),
          ));
        }
      }
      candidates.sort((a, b) {
        final s = b.size.compareTo(a.size);
        if (s != 0) return s;
        final ga = byId[a.id]?.gender == 'MALE' ? 0 : 1;
        final gb = byId[b.id]?.gender == 'MALE' ? 0 : 1;
        if (ga != gb) return ga.compareTo(gb);
        return hh.members.indexOf(a.id).compareTo(hh.members.indexOf(b.id));
      });
      for (final candidate in candidates) {
        final parentHh = householdOf[candidate.edge.fromMemberId]!;
        if (descends(parentHh, hh)) continue;
        hh.parent = parentHh;
        hh.anchor = candidate.id;
        hh.via = candidate.edge.fromMemberId;
        break;
      }
      // Keep the blood member on the left and the spouse who married in on the right.
      if (hh.members.length == 2 && hh.anchor == hh.members[1]) {
        hh.members = [hh.members[1], hh.members[0]];
      }
    }

    // 4. Populate each household's children (child households & reference cards).
    final refRecords = <({_Household household, int personId})>[];
    for (final hh in householdList) {
      final items = <int, _ChildItem>{};
      for (final memberId in hh.members) {
        for (final edge
            in childEdgesOf[memberId] ?? const <FamilyGraphEdge>[]) {
          final childId = edge.toMemberId;
          final own = householdOf[childId]!;
          if (own == hh) continue;
          final hung = own.parent == hh && own.anchor == childId;
          final item = items.putIfAbsent(
            childId,
            () => _ChildItem(
              household: hung ? own : null,
              personId: childId,
              parents: <int>[],
              adoptive: true,
              edgeId: edge.id,
            ),
          );
          if (!item.parents.contains(memberId)) {
            item.parents.add(memberId);
          }
          if (edge.kind == null || edge.kind == 'BIOLOGICAL') {
            item.adoptive = false;
          }
        }
      }
      for (final item in items.values) {
        item.parents.sort(
            (a, b) => hh.members.indexOf(a).compareTo(hh.members.indexOf(b)));
        if (item.household == null) {
          refRecords.add((household: hh, personId: item.personId));
        }
      }
      hh.items = items.values.toList();
    }

    List<_ChildItem> siblingSort(List<_ChildItem> list) {
      return List<_ChildItem>.from(list)
        ..sort((a, b) {
          final ba = _birthKey(byId[a.personId]);
          final bb = _birthKey(byId[b.personId]);
          if (ba != bb) return ba.compareTo(bb);
          return a.personId.compareTo(b.personId);
        });
    }

    // 5. Measure each household subtree contour relative to its first card.
    final boxes = <_Household, _Box>{};

    double unionOrigin(_Household hh, List<int> parents) {
      final indexes = [for (final id in parents) hh.members.indexOf(id)];
      if (indexes.length == 2 && (indexes[0] - indexes[1]).abs() == 1) {
        return math.max(indexes[0], indexes[1]) * _step - coupleGap / 2;
      }
      final sum = indexes.fold<double>(
        0,
        (acc, idx) => acc + idx * _step + nodeWidth / 2,
      );
      return sum / indexes.length;
    }

    List<double> unionSources(_Household hh, List<int> parents) {
      final indexes = [for (final id in parents) hh.members.indexOf(id)];
      if (indexes.length == 2 && (indexes[0] - indexes[1]).abs() == 1) {
        return [math.max(indexes[0], indexes[1]) * _step - coupleGap / 2];
      }
      return [for (final idx in indexes) idx * _step + nodeWidth / 2];
    }

    String groupKey(_ChildItem item) => item.parents.join('|');
    _Contour referenceContour() => _Contour([0], [nodeWidth]);

    late _Box Function(_Household) measure;

    _Contour itemContour(_ChildItem item) => item.household != null
        ? measure(item.household!).contour
        : referenceContour();

    double itemAnchor(_ChildItem item) => item.household != null
        ? item.household!.members.indexOf(item.personId) * _step + nodeWidth / 2
        : nodeWidth / 2;

    ({List<double> positions, _Contour contour, List<double> drops})
        packSiblings(List<_ChildItem> items) {
      final contours = [for (final item in items) itemContour(item)];
      final count = items.length;
      final gaps = List<List<double>>.generate(
        count,
        (i) => List<double>.generate(
          count,
          (j) => _separation(contours[i], contours[j], siblingGap),
        ),
      );
      final positions = <double>[0];
      for (var index = 1; index < count; index++) {
        var pos = double.negativeInfinity;
        for (var before = 0; before < index; before++) {
          pos = math.max(pos, positions[before] + gaps[before][index]);
        }
        positions.add(pos.isFinite ? pos : 0);
      }
      for (var pass = 0; pass < 8 && count > 2; pass++) {
        for (var index = 1; index < count - 1; index++) {
          var low = double.negativeInfinity;
          var high = double.infinity;
          for (var before = 0; before < index; before++) {
            low = math.max(low, positions[before] + gaps[before][index]);
          }
          for (var after = index + 1; after < count; after++) {
            high = math.min(high, positions[after] - gaps[index][after]);
          }
          final leftEdge = positions[index - 1] + contours[index - 1].right[0];
          final rightEdge = positions[index + 1] + contours[index + 1].left[0];
          final own = contours[index];
          final target =
              (leftEdge + rightEdge - own.left[0] - own.right[0]) / 2;
          positions[index] = math.min(high, math.max(low, target));
        }
      }
      final contour = _Contour.empty();
      for (var i = 0; i < count; i++) {
        _mergeContour(contour, contours[i], positions[i]);
      }
      final drops = [
        for (var i = 0; i < count; i++) positions[i] + itemAnchor(items[i]),
      ];
      return (positions: positions, contour: contour, drops: drops);
    }

    measure = (_Household hh) {
      final cached = boxes[hh];
      if (cached != null) return cached;

      final width = hh.members.length * _step - coupleGap;
      final grouped = <String, List<_ChildItem>>{};
      for (final item in hh.items) {
        grouped.putIfAbsent(groupKey(item), () => <_ChildItem>[]).add(item);
      }

      final sortedGroups = [
        for (final list in grouped.values) siblingSort(list),
      ]..sort((a, b) {
          final oa = unionOrigin(hh, a.first.parents);
          final ob = unionOrigin(hh, b.first.parents);
          if (oa != ob) return oa.compareTo(ob);
          return groupKey(a.first).compareTo(groupKey(b.first));
        });

      final packed = [
        for (final items in sortedGroups)
          () {
            final pack = packSiblings(items);
            final center = (pack.drops.first + pack.drops.last) / 2;
            return (
              items: items,
              pack: pack,
              ideal: unionOrigin(hh, items.first.parents) - center,
              weight: (items.length * items.length).toDouble(),
            );
          }(),
      ];

      final unionGaps = List<List<double>>.generate(
        packed.length,
        (i) => List<double>.generate(
          packed.length,
          (j) => _separation(
            packed[i].pack.contour,
            packed[j].pack.contour,
            unionGap,
          ),
        ),
      );

      _Cluster rigid(int first, int last) {
        final offsets = <double>[0];
        for (var index = first + 1; index <= last; index++) {
          var offset = double.negativeInfinity;
          for (var before = first; before < index; before++) {
            offset = math.max(
              offset,
              offsets[before - first] + unionGaps[before][index],
            );
          }
          offsets.add(offset.isFinite ? offset : 0);
        }
        var sum = 0.0;
        var weights = 0.0;
        for (var index = first; index <= last; index++) {
          sum += (packed[index].ideal - offsets[index - first]) *
              packed[index].weight;
          weights += packed[index].weight;
        }
        return _Cluster(
          first: first,
          last: last,
          offsets: offsets,
          start: weights > 0 ? sum / weights : 0,
        );
      }

      final clusters = <_Cluster>[];
      for (var index = 0; index < packed.length; index++) {
        clusters.add(rigid(index, index));
        while (clusters.length > 1) {
          final current = clusters.last;
          final previous = clusters[clusters.length - 2];
          var needed = double.negativeInfinity;
          for (var a = previous.first; a <= previous.last; a++) {
            for (var b = current.first; b <= current.last; b++) {
              needed = math.max(
                needed,
                previous.offsets[a - previous.first] +
                    unionGaps[a][b] -
                    current.offsets[b - current.first],
              );
            }
          }
          if (current.start - previous.start >= needed) break;
          clusters.removeRange(clusters.length - 2, clusters.length);
          clusters.add(rigid(previous.first, current.last));
        }
      }

      final starts = <double>[];
      for (final cluster in clusters) {
        for (final offset in cluster.offsets) {
          starts.add(cluster.start + offset);
        }
      }

      final contour = _Contour.empty();
      _mergeContour(contour, _Contour([0], [width]), 0);
      final lines = _Contour.empty();
      for (var i = 0; i < packed.length; i++) {
        final group = packed[i];
        final start = starts[i];
        final xs = <double>[
          ...unionSources(hh, group.items.first.parents),
          for (final drop in group.pack.drops) start + drop,
        ];
        final minX = xs.reduce(math.min);
        final maxX = xs.reduce(math.max);
        _mergeContour(lines, _Contour([minX], [maxX]), 0);
        _mergeContour(contour, group.pack.contour, start, levelOffset: 2);
      }
      if (packed.isNotEmpty) {
        _mergeContour(contour, lines, 0, levelOffset: 1);
      }

      final box = _Box(
        contour: contour,
        groups: [
          for (var i = 0; i < packed.length; i++)
            _Group(
              items: packed[i].items,
              start: starts[i],
              positions: packed[i].pack.positions,
            ),
        ],
      );
      boxes[hh] = box;
      return box;
    };

    // 6. Order root components and align secondary families by reference depth.
    final roots = [
      for (final hh in householdList)
        if (hh.parent == null) hh,
    ];
    final relativeDepth = <_Household, int>{};
    final rootOf = <_Household, _Household>{};
    void assignDepth(_Household hh, _Household top, int depth) {
      relativeDepth[hh] = depth;
      rootOf[hh] = top;
      for (final item in hh.items) {
        if (item.household != null) {
          assignDepth(item.household!, top, depth + 1);
        }
      }
    }

    for (final top in roots) {
      assignDepth(top, top, 0);
    }

    final peopleIn = <_Household, int>{};
    for (final hh in householdList) {
      final top = rootOf[hh]!;
      peopleIn[top] = (peopleIn[top] ?? 0) + hh.members.length;
    }

    bool isolated(_Household hh) =>
        hh.members.length == 1 &&
        hh.items.isEmpty &&
        !refRecords.any((ref) => ref.personId == hh.members.first);

    final ordered = <_Household>[];
    final rowOffset = <_Household, int>{};
    final pending = <_Household>{
      for (final top in roots)
        if (!isolated(top)) top,
    };

    final constraints = [
      for (final ref in refRecords)
        (
          from: rootOf[ref.household]!,
          fromDepth: relativeDepth[ref.household]! + 1,
          to: rootOf[householdOf[ref.personId]!]!,
          toDepth: relativeDepth[householdOf[ref.personId]!]!,
        ),
    ];

    while (pending.isNotEmpty) {
      int linked(_Household top) => constraints
          .where(
            (c) =>
                (c.from == top && rowOffset.containsKey(c.to)) ||
                (c.to == top && rowOffset.containsKey(c.from)),
          )
          .length;

      final candidates = pending.toList()
        ..sort((a, b) {
          final l = linked(b).compareTo(linked(a));
          if (l != 0) return l;
          final p = (peopleIn[b] ?? 0).compareTo(peopleIn[a] ?? 0);
          if (p != 0) return p;
          return a.members
              .reduce(math.min)
              .compareTo(b.members.reduce(math.min));
        });
      final top = candidates.first;
      pending.remove(top);

      final shifts = <int>[];
      for (final c in constraints) {
        if (c.from == top && rowOffset.containsKey(c.to)) {
          shifts.add(rowOffset[c.to]! + c.toDepth - c.fromDepth);
        } else if (c.to == top && rowOffset.containsKey(c.from)) {
          shifts.add(rowOffset[c.from]! + c.fromDepth - c.toDepth);
        }
      }
      rowOffset[top] = shifts.isNotEmpty ? shifts.reduce(math.min) : 0;
      ordered.add(top);
    }

    final loners = [
      for (final top in roots)
        if (isolated(top)) top,
    ];
    var lowest = 0;
    for (final v in rowOffset.values) {
      lowest = math.min(lowest, v);
    }

    // 7. Place all households and reference cards on whole pixels.
    final founderGenerations = _computeFounderGenerations(graph);
    final rawPlaced = <({
      FamilyGraphNode node,
      double x,
      double y,
      int depth,
      bool householdLead,
    })>[];
    final spots = <_Spot>[];

    double rowTop(int depth) =>
        canvasPadding + depth * (nodeHeight + generationGap);
    var maxDepth = 0;

    void place(_Household hh, double left, int depth) {
      hh.depth = depth;
      maxDepth = math.max(maxDepth, depth);
      final leadId = hh.anchor ?? hh.members.first;
      for (var i = 0; i < hh.members.length; i++) {
        final id = hh.members[i];
        rawPlaced.add((
          node: byId[id]!,
          x: left + i * _step,
          y: rowTop(depth),
          depth: depth,
          householdLead: id == leadId,
        ));
      }
      for (final group in measure(hh).groups) {
        for (var i = 0; i < group.items.length; i++) {
          final item = group.items[i];
          final x = left + group.start + group.positions[i];
          if (item.household != null) {
            place(item.household!, x, depth + 1);
          } else {
            spots.add(_Spot(
              household: hh,
              item: item,
              x: x,
              depth: depth + 1,
            ));
            maxDepth = math.max(maxDepth, depth + 1);
          }
        }
      }
    }

    var cursor = 0.0;
    for (final top in ordered) {
      final contour = measure(top).contour;
      final finiteLeft = contour.left.where((v) => v.isFinite);
      final finiteRight = contour.right.where((v) => v.isFinite);
      final left = finiteLeft.isEmpty ? 0.0 : finiteLeft.reduce(math.min);
      final right =
          finiteRight.isEmpty ? nodeWidth : finiteRight.reduce(math.max);
      place(top, cursor - left, (rowOffset[top] ?? 0) - lowest);
      cursor += (right - left) + rootGap;
    }
    for (final top in loners) {
      place(top, cursor, 0 - lowest);
      cursor += nodeWidth + siblingGap;
    }

    var minX = 0.0;
    for (final p in rawPlaced) {
      minX = math.min(minX, p.x);
    }
    for (final s in spots) {
      minX = math.min(minX, s.x);
    }
    final shiftX = canvasPadding - minX;

    final layoutNodes = <LayoutNode>[];
    final layoutById = <int, LayoutNode>{};
    for (final p in rawPlaced) {
      final placed = LayoutNode(
        node: p.node,
        generation: p.depth + 1,
        depth: p.depth,
        numberedGeneration: founderGenerations[p.node.id],
        x: (p.x + shiftX).roundToDouble(),
        y: p.y.roundToDouble(),
        width: nodeWidth,
        height: nodeHeight,
        householdLead: p.householdLead,
      );
      layoutNodes.add(placed);
      layoutById[p.node.id] = placed;
    }
    for (final s in spots) {
      s.x = (s.x + shiftX).roundToDouble();
    }

    // Build generation directory groups (sorted top -> bottom, left -> right).
    final nodesByGen = <int, List<LayoutNode>>{};
    for (final node in layoutNodes) {
      nodesByGen.putIfAbsent(node.generation, () => <LayoutNode>[]).add(node);
    }
    final sortedGens = nodesByGen.keys.toList()..sort();
    final generations = <GenerationGroup>[
      for (final gen in sortedGens)
        GenerationGroup(
          generation: gen,
          nodes: List<LayoutNode>.unmodifiable(
            List<LayoutNode>.from(nodesByGen[gen]!)
              ..sort((a, b) => a.x.compareTo(b.x)),
          ),
        ),
    ];

    // Build reference cards with relation hint ("Vợ của ...").
    int? viaOf(int personId) {
      final home = householdOf[personId]!;
      if (home.anchor == personId) return home.via;
      if (home.anchor != null) return home.anchor;
      for (final id in home.members) {
        if (id != personId) return id;
      }
      return null;
    }

    final placedReferences = <LayoutReference>[];
    final refSpotByKey = <String, _Spot>{};
    for (final spot in spots) {
      final personId = spot.item.personId;
      final key = '${spot.household.key}:$personId';
      refSpotByKey[key] = spot;
      final viaId = viaOf(personId);
      _PartnerLinkInfo? viaLink;
      if (viaId != null) {
        for (final l in links[personId] ?? const <_PartnerLinkInfo>[]) {
          if (l.other == viaId) {
            viaLink = l;
            break;
          }
        }
      }
      final relation = viaId == null
          ? ReferenceRelation.other
          : householdOf[personId]!.anchor == personId
              ? ReferenceRelation.parent
              : viaLink != null
                  ? (viaLink.married
                      ? ReferenceRelation.spouse
                      : ReferenceRelation.coparent)
                  : ReferenceRelation.other;
      placedReferences.add(
        LayoutReference(
          key: key,
          node: byId[personId]!,
          x: spot.x,
          y: rowTop(spot.depth).roundToDouble(),
          width: nodeWidth,
          height: nodeHeight,
          depth: spot.depth,
          via: viaId == null ? null : byId[viaId],
          relation: relation,
        ),
      );
    }

    // 8. Partner connectors (double gold lines + heart) & co-parent connectors.
    final spouseConnectors = <SpouseConnector>[];
    final drawnSpousePairs = <String>{};
    String pairKey(int a, int b) => a < b ? '$a:$b' : '$b:$a';

    for (final edge in partnerEdges) {
      final a = layoutById[edge.fromMemberId];
      final b = layoutById[edge.toMemberId];
      if (a == null || b == null) continue;
      if (!drawnSpousePairs.add(pairKey(a.node.id, b.node.id))) continue;
      final left = a.x <= b.x ? a : b;
      final right = a.x <= b.x ? b : a;
      final adjacent =
          left.y == right.y && ((right.x - left.x) - _step).abs() < 1.0;
      if (adjacent) {
        final start = LayoutPoint(left.rightX, left.centerY);
        final end = LayoutPoint(right.x, right.centerY);
        spouseConnectors.add(
          SpouseConnector(
            edgeId: edge.id,
            fromMemberId: edge.fromMemberId,
            toMemberId: edge.toMemberId,
            from: start,
            to: end,
            isEnded: edge.isPartnershipEnded,
            heart: LayoutPoint(start.x + coupleGap / 2, left.centerY),
          ),
        );
      } else {
        spouseConnectors.add(
          SpouseConnector(
            edgeId: edge.id,
            fromMemberId: edge.fromMemberId,
            toMemberId: edge.toMemberId,
            from: LayoutPoint(left.centerX, left.y),
            to: LayoutPoint(right.centerX, right.y),
            isEnded: edge.isPartnershipEnded,
            archTopY: math.min(left.y, right.y) - 22,
          ),
        );
      }
    }

    final marriedPairs = <String>{
      for (final edge in partnerEdges)
        pairKey(edge.fromMemberId, edge.toMemberId),
    };
    final coParentConnectors = <CoParentConnector>[];
    for (final hh in householdList) {
      for (var i = 1; i < hh.members.length; i++) {
        final prevId = hh.members[i - 1];
        final curId = hh.members[i];
        if (marriedPairs.contains(pairKey(prevId, curId))) continue;
        final hasUnmarriedLink = (links[curId] ?? const <_PartnerLinkInfo>[])
            .any((l) => l.other == prevId && !l.married);
        if (!hasUnmarriedLink) continue;
        final left = layoutById[prevId];
        final right = layoutById[curId];
        if (left == null || right == null) continue;
        final start = LayoutPoint(left.rightX, left.centerY);
        final end = LayoutPoint(right.x, right.centerY);
        coParentConnectors.add(
          CoParentConnector(
            leftMemberId: prevId,
            rightMemberId: curId,
            from: start,
            to: end,
            ring: LayoutPoint((start.x + end.x) / 2, left.centerY),
          ),
        );
      }
    }

    // 9. Family lines (one clean trunk + stacked bus + drops per union).
    final familyLines = <FamilyLineConnector>[];
    final parentChildConnectors = <ParentChildConnector>[];

    for (final hh in householdList) {
      final box = boxes[hh];
      if (box == null || box.groups.isEmpty) continue;
      final firstNode = layoutById[hh.members.first];
      if (firstNode == null) continue;
      final top = rowTop(hh.depth).roundToDouble();
      final left = firstNode.x;

      final pendingLines = <_SiblingLineSpec>[];
      for (final group in box.groups) {
        final parents = group.items.first.parents;
        final relSources = unionSources(hh, parents);
        final fromHeart = relSources.length == 1 && parents.length == 2;
        final sources = [
          for (final rx in relSources)
            LayoutPoint(
              (left + rx).roundToDouble(),
              (fromHeart ? top + nodeHeight / 2 : top + nodeHeight)
                  .roundToDouble(),
            ),
        ];
        final targets = <({_ChildItem item, double x})>[];
        for (final item in group.items) {
          final double tx;
          if (item.household != null) {
            tx = layoutById[item.personId]!.centerX;
          } else {
            final spot = refSpotByKey['${hh.key}:${item.personId}']!;
            tx = spot.x + nodeWidth / 2;
          }
          targets.add((item: item, x: tx.roundToDouble()));
        }
        final allXs = <double>[
          for (final s in sources) s.x,
          for (final t in targets) t.x,
        ];
        pendingLines.add(
          _SiblingLineSpec(
            items: group.items,
            parents: parents,
            sources: sources,
            targets: targets,
            fromX: allXs.reduce(math.min),
            toX: allXs.reduce(math.max),
          ),
        );
      }

      final levels = _stackLevels(pendingLines);
      final childTop = rowTop(hh.depth + 1).roundToDouble();

      for (var i = 0; i < pendingLines.length; i++) {
        final line = pendingLines[i];
        final busY =
            (top + nodeHeight + generationGap / 2 + levels[i] * _busStep)
                .roundToDouble();
        final drops = <FamilyDropConnector>[
          for (final target in line.targets)
            FamilyDropConnector(
              childId: target.item.personId,
              x: target.x,
              topY: childTop,
              isAdoptive: target.item.adoptive,
              isReference: target.item.household == null,
            ),
        ];
        familyLines.add(
          FamilyLineConnector(
            id: '${hh.key}:${line.parents.join('-')}',
            parentIds: List<int>.unmodifiable(line.parents),
            childIds: List<int>.unmodifiable(
              [for (final item in line.items) item.personId],
            ),
            stems: List<LayoutPoint>.unmodifiable(line.sources),
            busFromX: line.fromX,
            busToX: line.toX,
            busY: busY,
            drops: List<FamilyDropConnector>.unmodifiable(drops),
          ),
        );

        final primaryOrigin = line.sources.first;
        for (final target in line.targets) {
          parentChildConnectors.add(
            ParentChildConnector(
              edgeId: target.item.edgeId,
              isAdoptive: target.item.adoptive,
              points: <LayoutPoint>[
                primaryOrigin,
                LayoutPoint(primaryOrigin.x, busY),
                LayoutPoint(target.x, busY),
                LayoutPoint(target.x, childTop),
              ],
            ),
          );
        }
      }
    }

    var rightMost = canvasPadding + nodeWidth;
    for (final n in layoutNodes) {
      rightMost = math.max(rightMost, n.rightX);
    }
    for (final r in placedReferences) {
      rightMost = math.max(rightMost, r.x + r.width);
    }
    final totalWidth = math.max(360.0, rightMost + canvasPadding);
    final totalHeight = math.max(
      260.0,
      canvasPadding * 2 +
          (maxDepth + 1) * nodeHeight +
          maxDepth * generationGap,
    );

    final focusNode =
        graph.focusMemberId == null ? null : layoutById[graph.focusMemberId!];

    // Center initial camera cleanly on the primary root household (e.g. founding couple).
    LayoutPoint? initialTargetCenter;
    if (ordered.isNotEmpty) {
      final primaryRoot = ordered.first;
      final first = layoutById[primaryRoot.members.first];
      final last = layoutById[primaryRoot.members.last];
      if (first != null && last != null) {
        initialTargetCenter = LayoutPoint(
          (first.x + last.rightX) / 2,
          first.y,
        );
      }
    } else if (layoutNodes.isNotEmpty) {
      initialTargetCenter = LayoutPoint(
        layoutNodes.first.centerX,
        layoutNodes.first.y,
      );
    }

    return TreeLayoutResult(
      width: totalWidth,
      height: totalHeight,
      nodes: List<LayoutNode>.unmodifiable(layoutNodes),
      references: List<LayoutReference>.unmodifiable(placedReferences),
      generations: List<GenerationGroup>.unmodifiable(generations),
      spouseConnectors: List<SpouseConnector>.unmodifiable(spouseConnectors),
      coParentConnectors:
          List<CoParentConnector>.unmodifiable(coParentConnectors),
      familyLines: List<FamilyLineConnector>.unmodifiable(familyLines),
      parentChildConnectors:
          List<ParentChildConnector>.unmodifiable(parentChildConnectors),
      focusNode: focusNode,
      initialTargetCenter: initialTargetCenter,
    );
  }

  /// Computes founder-based "Đời thứ N" matching Web's `generations.ts`.
  static Map<int, int> _computeFounderGenerations(FamilyGraph graph) {
    final byId = <int, FamilyGraphNode>{
      for (final node in graph.nodes) node.id: node,
    };
    final children = <int, List<int>>{};
    final hasParent = <int>{};
    for (final edge in graph.edges) {
      if (!edge.isParentChild || edge.fromMemberId == edge.toMemberId) continue;
      if (!byId.containsKey(edge.fromMemberId) ||
          !byId.containsKey(edge.toMemberId)) {
        continue;
      }
      children
          .putIfAbsent(edge.fromMemberId, () => <int>[])
          .add(edge.toMemberId);
      hasParent.add(edge.toMemberId);
    }

    int descendantTotal(int start) {
      final seen = <int>{start};
      final queue = <int>[start];
      for (var i = 0; i < queue.length; i++) {
        for (final child in children[queue[i]] ?? const <int>[]) {
          if (seen.add(child)) queue.add(child);
        }
      }
      return seen.length - 1;
    }

    final roots = [
      for (final node in graph.nodes)
        if (!hasParent.contains(node.id) && children.containsKey(node.id)) node,
    ];
    if (roots.isEmpty) return const <int, int>{};

    roots.sort((a, b) {
      final s = descendantTotal(b.id).compareTo(descendantTotal(a.id));
      if (s != 0) return s;
      final ga = a.gender == 'MALE' ? 0 : 1;
      final gb = b.gender == 'MALE' ? 0 : 1;
      if (ga != gb) return ga.compareTo(gb);
      final ba = _birthKey(a);
      final bb = _birthKey(b);
      if (ba != bb) return ba.compareTo(bb);
      return a.id.compareTo(b.id);
    });

    final founder = roots.first;
    final of = <int, int>{founder.id: 1};
    final queue = <int>[founder.id];
    for (var i = 0; i < queue.length; i++) {
      final id = queue[i];
      final gen = of[id]!;
      for (final child in children[id] ?? const <int>[]) {
        if (!of.containsKey(child)) {
          of[child] = gen + 1;
          queue.add(child);
        }
      }
    }

    // Spouses married into the lineage share their partner's generation.
    final married = <int, int>{};
    for (final edge in graph.edges) {
      if (!edge.isPartnership) continue;
      final a = of[edge.fromMemberId];
      final b = of[edge.toMemberId];
      if (a != null && b == null && byId.containsKey(edge.toMemberId)) {
        final prev = married[edge.toMemberId];
        married[edge.toMemberId] = prev == null ? a : math.min(prev, a);
      }
      if (b != null && a == null && byId.containsKey(edge.fromMemberId)) {
        final prev = married[edge.fromMemberId];
        married[edge.fromMemberId] = prev == null ? b : math.min(prev, b);
      }
    }
    of.addAll(married);

    // Unmarried co-parents sharing a child with a numbered member take their number.
    final parentsByChild = <int, Set<int>>{};
    for (final edge in graph.edges) {
      if (!edge.isParentChild || edge.fromMemberId == edge.toMemberId) continue;
      if (!byId.containsKey(edge.fromMemberId) ||
          !byId.containsKey(edge.toMemberId)) {
        continue;
      }
      parentsByChild
          .putIfAbsent(edge.toMemberId, () => <int>{})
          .add(edge.fromMemberId);
    }
    final coParents = <int, int>{};
    for (final parents in parentsByChild.values) {
      if (parents.length != 2) continue;
      final list = parents.toList();
      final a = list[0];
      final b = list[1];
      final known = of.containsKey(a)
          ? a
          : of.containsKey(b)
              ? b
              : null;
      if (known == null) continue;
      final other = known == a ? b : a;
      if (of.containsKey(other)) continue;
      final gen = of[known]!;
      final prev = coParents[other];
      coParents[other] = prev == null ? gen : math.min(prev, gen);
    }
    of.addAll(coParents);
    return of;
  }

  static double _birthKey(FamilyGraphNode? node) {
    if (node == null) return double.maxFinite;
    final earliest = node.earliestBirth;
    final latest = node.latestBirth;
    if (earliest != null && earliest.isNotEmpty && earliest == latest) {
      final parsed = DateTime.tryParse('${earliest}T00:00:00Z');
      if (parsed != null) {
        return parsed.millisecondsSinceEpoch / 86400000.0;
      }
    }
    int? year = node.birthYear;
    if (year == null && earliest != null && earliest.length >= 4) {
      year = int.tryParse(earliest.substring(0, 4));
    }
    if (year != null) {
      return DateTime.utc(year, 7, 1).millisecondsSinceEpoch / 86400000.0;
    }
    return double.maxFinite;
  }

  static void _mergeContour(
    _Contour into,
    _Contour from,
    double dx, {
    int levelOffset = 0,
  }) {
    for (var level = 0; level < from.left.length; level++) {
      final target = level + levelOffset;
      while (into.left.length <= target) {
        into.left.add(double.infinity);
        into.right.add(double.negativeInfinity);
      }
      final leftVal = from.left[level];
      if (!leftVal.isFinite) continue;
      into.left[target] = math.min(into.left[target], leftVal + dx);
      into.right[target] = math.max(into.right[target], from.right[level] + dx);
    }
  }

  static double _separation(_Contour a, _Contour b, double rowGap) {
    var shift = double.negativeInfinity;
    final levels = math.min(a.left.length, b.left.length);
    for (var level = 0; level < levels; level++) {
      if (!a.right[level].isFinite || !b.left[level].isFinite) continue;
      final gap = level.isEven ? rowGap : _lineGap;
      shift = math.max(shift, a.right[level] + gap - b.left[level]);
    }
    return shift;
  }

  static List<double> _stackLevels(List<_SiblingLineSpec> lines) {
    bool overlaps(_SiblingLineSpec a, _SiblingLineSpec b) =>
        a.fromX < b.toX && b.fromX < a.toX;

    var anyOverlap = false;
    for (var i = 0; i < lines.length && !anyOverlap; i++) {
      for (var j = i + 1; j < lines.length; j++) {
        if (overlaps(lines[i], lines[j])) {
          anyOverlap = true;
          break;
        }
      }
    }
    if (!anyOverlap) {
      return List<double>.filled(lines.length, 0);
    }

    bool within(double x, _SiblingLineSpec line) =>
        x > line.fromX && x < line.toX;

    int cost(_SiblingLineSpec upper, _SiblingLineSpec lower) {
      if (!overlaps(upper, lower)) return 0;
      var total = 0;
      for (final t in upper.targets) {
        if (within(t.x, lower)) total++;
      }
      for (final s in lower.sources) {
        if (within(s.x, upper)) total++;
      }
      return total;
    }

    final indexes = List<int>.generate(lines.length, (i) => i);
    var best = indexes;
    var bestCost = 0x7fffffff;

    void permute(List<int> order, List<int> rest) {
      if (rest.isEmpty) {
        var total = 0;
        for (var i = 0; i < order.length; i++) {
          for (var j = i + 1; j < order.length; j++) {
            total += cost(lines[order[i]], lines[order[j]]);
          }
        }
        if (total < bestCost) {
          bestCost = total;
          best = order;
        }
        return;
      }
      for (var i = 0; i < rest.length; i++) {
        final next = rest[i];
        permute(
          [...order, next],
          [
            for (var j = 0; j < rest.length; j++)
              if (j != i) rest[j],
          ],
        );
      }
    }

    if (lines.length <= 6) {
      permute(const <int>[], indexes);
    }
    final levels = List<double>.filled(lines.length, 0);
    for (var position = 0; position < best.length; position++) {
      levels[best[position]] = position - (lines.length - 1) / 2.0;
    }
    return levels;
  }
}

class _Contour {
  _Contour(this.left, this.right);
  _Contour.empty()
      : left = <double>[],
        right = <double>[];

  final List<double> left;
  final List<double> right;
}

class _PartnerLinkInfo {
  const _PartnerLinkInfo({
    required this.other,
    required this.married,
    required this.ended,
    required this.edgeId,
  });

  final int other;
  final bool married;
  final bool ended;
  final int edgeId;
}

class _Household {
  _Household({required this.key, required this.members});

  final int key;
  List<int> members;
  _Household? parent;
  int? anchor;
  int? via;
  List<_ChildItem> items = <_ChildItem>[];
  int depth = 0;
}

class _ChildItem {
  _ChildItem({
    required this.household,
    required this.personId,
    required this.parents,
    required this.adoptive,
    required this.edgeId,
  });

  final _Household? household;
  final int personId;
  final List<int> parents;
  bool adoptive;
  final int edgeId;
}

class _Group {
  const _Group({
    required this.items,
    required this.start,
    required this.positions,
  });

  final List<_ChildItem> items;
  final double start;
  final List<double> positions;
}

class _Box {
  const _Box({required this.contour, required this.groups});

  final _Contour contour;
  final List<_Group> groups;
}

class _Cluster {
  const _Cluster({
    required this.first,
    required this.last,
    required this.offsets,
    required this.start,
  });

  final int first;
  final int last;
  final List<double> offsets;
  final double start;
}

class _Spot {
  _Spot({
    required this.household,
    required this.item,
    required this.x,
    required this.depth,
  });

  final _Household household;
  final _ChildItem item;
  double x;
  final int depth;
}

class _SiblingLineSpec {
  const _SiblingLineSpec({
    required this.items,
    required this.parents,
    required this.sources,
    required this.targets,
    required this.fromX,
    required this.toX,
  });

  final List<_ChildItem> items;
  final List<int> parents;
  final List<LayoutPoint> sources;
  final List<({_ChildItem item, double x})> targets;
  final double fromX;
  final double toX;
}
