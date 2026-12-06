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
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final FamilyGraphNode node;
  final int generation;
  final double x;
  final double y;
  final double width;
  final double height;

  double get centerX => x + width / 2;
  double get centerY => y + height / 2;
  double get bottomY => y + height;
  double get rightX => x + width;
}

class SpouseConnector {
  const SpouseConnector({
    required this.edgeId,
    required this.from,
    required this.to,
    required this.isEnded,
  });

  final int edgeId;
  final LayoutPoint from;
  final LayoutPoint to;
  final bool isEnded;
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
    this.focusNode,
  });

  final double width;
  final double height;
  final List<LayoutNode> nodes;
  final List<GenerationGroup> generations;
  final List<SpouseConnector> spouseConnectors;
  final List<ParentChildConnector> parentChildConnectors;
  final LayoutNode? focusNode;

  LayoutNode? nodeById(int id) {
    for (final item in nodes) {
      if (item.node.id == id) {
        return item;
      }
    }
    return null;
  }
}

/// Deterministic pure-Dart top-down genealogy layout engine.
abstract final class TreeLayoutEngine {
  static const double nodeWidth = 172.0;
  static const double nodeHeight = 84.0;
  static const double coupleGap = 24.0;
  static const double unitGap = 36.0;
  static const double generationGap = 110.0;
  static const double canvasPadding = 48.0;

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

    final nodeMap = <int, FamilyGraphNode>{
      for (final node in graph.nodes) node.id: node,
    };
    final parentsByChild = <int, List<int>>{};
    final childrenByParent = <int, List<int>>{};
    final partnersByMember = <int, List<int>>{};
    final parentEdges = <FamilyGraphEdge>[];
    final spouseEdges = <FamilyGraphEdge>[];

    for (final edge in graph.edges) {
      if (!nodeMap.containsKey(edge.fromMemberId) ||
          !nodeMap.containsKey(edge.toMemberId) ||
          edge.fromMemberId == edge.toMemberId) {
        continue;
      }
      if (edge.isParentChild) {
        parentEdges.add(edge);
        childrenByParent
            .putIfAbsent(edge.fromMemberId, () => <int>[])
            .add(edge.toMemberId);
        parentsByChild
            .putIfAbsent(edge.toMemberId, () => <int>[])
            .add(edge.fromMemberId);
      } else if (edge.isPartnership) {
        spouseEdges.add(edge);
        partnersByMember
            .putIfAbsent(edge.fromMemberId, () => <int>[])
            .add(edge.toMemberId);
        partnersByMember
            .putIfAbsent(edge.toMemberId, () => <int>[])
            .add(edge.fromMemberId);
      }
    }

    final levels = _assignGenerations(
      graph.nodes,
      parentsByChild,
      childrenByParent,
      partnersByMember,
    );

    final byGen = <int, List<FamilyGraphNode>>{};
    for (final node in graph.nodes) {
      final gen = levels[node.id] ?? 1;
      byGen.putIfAbsent(gen, () => <FamilyGraphNode>[]).add(node);
    }
    final sortedGens = byGen.keys.toList()..sort();

    // Build horizontal units (couples stay adjacent) and order each generation
    // by parent barycenter from the generation above to reduce crossings.
    final rowUnits = <int, List<List<FamilyGraphNode>>>{};
    final tempXById = <int, double>{};
    var maxRowWidth = nodeWidth;

    for (final gen in sortedGens) {
      final members = List<FamilyGraphNode>.from(byGen[gen]!);
      members.sort((a, b) => _compareMembers(a, b, parentsByChild, tempXById));
      final used = <int>{};
      final units = <List<FamilyGraphNode>>[];

      for (final member in members) {
        if (used.contains(member.id)) {
          continue;
        }
        used.add(member.id);
        final unit = <FamilyGraphNode>[member];
        final partners = partnersByMember[member.id] ?? const <int>[];
        for (final partnerId in partners) {
          if (used.contains(partnerId)) {
            continue;
          }
          if (levels[partnerId] == gen && nodeMap.containsKey(partnerId)) {
            used.add(partnerId);
            unit.add(nodeMap[partnerId]!);
          }
        }
        units.add(unit);
      }

      units.sort((a, b) {
        final ax = _unitBarycenter(a, parentsByChild, tempXById);
        final bx = _unitBarycenter(b, parentsByChild, tempXById);
        if (ax != bx) {
          return ax.compareTo(bx);
        }
        return a.first.id.compareTo(b.first.id);
      });

      final width = _rowWidth(units);
      maxRowWidth = math.max(maxRowWidth, width);
      rowUnits[gen] = units;

      var cursor = 0.0;
      for (final unit in units) {
        for (var i = 0; i < unit.length; i++) {
          tempXById[unit[i].id] = cursor + nodeWidth / 2;
          cursor += nodeWidth;
          if (i < unit.length - 1) {
            cursor += coupleGap;
          }
        }
        cursor += unitGap;
      }
    }

    final totalWidth = math.max(360.0, maxRowWidth + canvasPadding * 2);
    final totalHeight = math.max(
      260.0,
      canvasPadding * 2 +
          sortedGens.length * nodeHeight +
          math.max(0, sortedGens.length - 1) * generationGap,
    );

    final layoutNodes = <LayoutNode>[];
    final layoutById = <int, LayoutNode>{};
    final generations = <GenerationGroup>[];

    for (var rowIndex = 0; rowIndex < sortedGens.length; rowIndex++) {
      final gen = sortedGens[rowIndex];
      final units = rowUnits[gen]!;
      final width = _rowWidth(units);
      var cursorX = (totalWidth - width) / 2;
      final y = canvasPadding + rowIndex * (nodeHeight + generationGap);
      final genNodes = <LayoutNode>[];

      for (var u = 0; u < units.length; u++) {
        final unit = units[u];
        for (var i = 0; i < unit.length; i++) {
          final placed = LayoutNode(
            node: unit[i],
            generation: gen,
            x: cursorX,
            y: y,
            width: nodeWidth,
            height: nodeHeight,
          );
          layoutNodes.add(placed);
          layoutById[unit[i].id] = placed;
          genNodes.add(placed);
          cursorX += nodeWidth;
          if (i < unit.length - 1) {
            cursorX += coupleGap;
          }
        }
        if (u < units.length - 1) {
          cursorX += unitGap;
        }
      }
      generations.add(GenerationGroup(generation: gen, nodes: genNodes));
    }

    final spouseConnectors = <SpouseConnector>[];
    final drawnSpousePairs = <String>{};
    final coupleMidpointByPair = <String, LayoutPoint>{};

    for (final edge in spouseEdges) {
      final a = layoutById[edge.fromMemberId];
      final b = layoutById[edge.toMemberId];
      if (a == null || b == null) {
        continue;
      }
      final minId = math.min(a.node.id, b.node.id);
      final maxId = math.max(a.node.id, b.node.id);
      final pairKey = '$minId:$maxId';
      if (!drawnSpousePairs.add(pairKey)) {
        continue;
      }
      final left = a.x <= b.x ? a : b;
      final right = a.x <= b.x ? b : a;
      final start = LayoutPoint(left.rightX, left.centerY);
      final end = LayoutPoint(right.x, right.centerY);
      spouseConnectors.add(
        SpouseConnector(
          edgeId: edge.id,
          from: start,
          to: end,
          isEnded: edge.isPartnershipEnded,
        ),
      );
      if (left.generation == right.generation) {
        coupleMidpointByPair[pairKey] = LayoutPoint(
          (start.x + end.x) / 2,
          left.bottomY,
        );
      }
    }

    final parentChildConnectors = <ParentChildConnector>[];
    final drawnChildFromCouple = <String>{};

    for (final edge in parentEdges) {
      final parent = layoutById[edge.fromMemberId];
      final child = layoutById[edge.toMemberId];
      if (parent == null || child == null) {
        continue;
      }

      // If both biological/shared parents of this child form an adjacent couple,
      // draw a clean shared stem from the couple midpoint instead of two overlapping lines.
      LayoutPoint origin = LayoutPoint(parent.centerX, parent.bottomY);
      final childParents = parentsByChild[child.node.id] ?? const <int>[];
      var mergedWithCouple = false;
      for (final otherParentId in childParents) {
        if (otherParentId == parent.node.id) {
          continue;
        }
        final minId = math.min(parent.node.id, otherParentId);
        final maxId = math.max(parent.node.id, otherParentId);
        final pairKey = '$minId:$maxId';
        final coupleMid = coupleMidpointByPair[pairKey];
        if (coupleMid != null) {
          final dedupKey = '$pairKey->${child.node.id}';
          if (!drawnChildFromCouple.add(dedupKey)) {
            mergedWithCouple = true;
            break;
          }
          origin = coupleMid;
          break;
        }
      }
      if (mergedWithCouple) {
        continue;
      }

      final target = LayoutPoint(child.centerX, child.y);
      final midY = origin.y + (target.y - origin.y) * 0.5;
      parentChildConnectors.add(
        ParentChildConnector(
          edgeId: edge.id,
          isAdoptive: edge.isAdoptiveOrLegal,
          points: <LayoutPoint>[
            origin,
            LayoutPoint(origin.x, midY),
            LayoutPoint(target.x, midY),
            target,
          ],
        ),
      );
    }

    final focusNode =
        graph.focusMemberId == null ? null : layoutById[graph.focusMemberId!];

    return TreeLayoutResult(
      width: totalWidth,
      height: totalHeight,
      nodes: List<LayoutNode>.unmodifiable(layoutNodes),
      generations: List<GenerationGroup>.unmodifiable(generations),
      spouseConnectors: List<SpouseConnector>.unmodifiable(spouseConnectors),
      parentChildConnectors:
          List<ParentChildConnector>.unmodifiable(parentChildConnectors),
      focusNode: focusNode,
    );
  }

  static Map<int, int> _assignGenerations(
    List<FamilyGraphNode> nodes,
    Map<int, List<int>> parentsByChild,
    Map<int, List<int>> childrenByParent,
    Map<int, List<int>> partnersByMember,
  ) {
    final levels = <int, int>{for (final node in nodes) node.id: 0};
    final maxPasses = math.max(4, nodes.length * 2);

    // Longest-path relaxation with cycle guard.
    for (var pass = 0; pass < maxPasses; pass++) {
      var changed = false;
      for (final entry in childrenByParent.entries) {
        final parentLevel = levels[entry.key] ?? 0;
        for (final childId in entry.value) {
          final currentChild = levels[childId] ?? 0;
          if (currentChild < parentLevel + 1) {
            levels[childId] = parentLevel + 1;
            changed = true;
          }
        }
      }
      for (final entry in partnersByMember.entries) {
        final aLevel = levels[entry.key] ?? 0;
        for (final partnerId in entry.value) {
          final bLevel = levels[partnerId] ?? 0;
          final aligned = math.max(aLevel, bLevel);
          if (aLevel != aligned) {
            levels[entry.key] = aligned;
            changed = true;
          }
          if (bLevel != aligned) {
            levels[partnerId] = aligned;
            changed = true;
          }
        }
      }
      if (!changed) {
        break;
      }
    }

    // Lift root parents without ancestors so they sit directly above their children
    // instead of floating at level 0 if a child was pushed deeper by a spouse's lineage.
    for (final node in nodes) {
      final hasParents = (parentsByChild[node.id] ?? const <int>[]).isNotEmpty;
      final children = childrenByParent[node.id] ?? const <int>[];
      if (!hasParents && children.isNotEmpty) {
        var minChild = levels[children.first] ?? 1;
        for (final childId in children) {
          minChild = math.min(minChild, levels[childId] ?? 1);
        }
        final target = math.max(0, minChild - 1);
        if ((levels[node.id] ?? 0) < target) {
          levels[node.id] = target;
          for (final partnerId in partnersByMember[node.id] ?? const <int>[]) {
            if ((parentsByChild[partnerId] ?? const <int>[]).isEmpty) {
              levels[partnerId] = math.max(levels[partnerId] ?? 0, target);
            }
          }
        }
      }
    }

    var minLevel = levels.values.first;
    for (final level in levels.values) {
      minLevel = math.min(minLevel, level);
    }
    return <int, int>{
      for (final entry in levels.entries)
        entry.key: (entry.value - minLevel) + 1,
    };
  }

  static double _unitBarycenter(
    List<FamilyGraphNode> unit,
    Map<int, List<int>> parentsByChild,
    Map<int, double> parentX,
  ) {
    var sum = 0.0;
    var count = 0;
    for (final member in unit) {
      for (final parentId in parentsByChild[member.id] ?? const <int>[]) {
        final px = parentX[parentId];
        if (px != null) {
          sum += px;
          count++;
        }
      }
    }
    if (count == 0) {
      return double.infinity;
    }
    return sum / count;
  }

  static int _compareMembers(
    FamilyGraphNode a,
    FamilyGraphNode b,
    Map<int, List<int>> parentsByChild,
    Map<int, double> parentX,
  ) {
    final ax = _unitBarycenter([a], parentsByChild, parentX);
    final bx = _unitBarycenter([b], parentsByChild, parentX);
    if (ax != bx) {
      return ax.compareTo(bx);
    }
    final aBirth = a.birthYear ?? 99999;
    final bBirth = b.birthYear ?? 99999;
    if (aBirth != bBirth) {
      return aBirth.compareTo(bBirth);
    }
    return a.id.compareTo(b.id);
  }

  static double _rowWidth(List<List<FamilyGraphNode>> units) {
    if (units.isEmpty) {
      return 0;
    }
    var width = 0.0;
    for (var u = 0; u < units.length; u++) {
      final count = units[u].length;
      width += count * nodeWidth + math.max(0, count - 1) * coupleGap;
      if (u < units.length - 1) {
        width += unitGap;
      }
    }
    return width;
  }
}
