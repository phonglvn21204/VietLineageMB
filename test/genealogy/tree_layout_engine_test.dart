import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/domain/genealogy/tree_layout_engine.dart';
import 'package:vietlineage_mobile/domain/models/family_graph.dart';
import 'package:vietlineage_mobile/presentation/genealogy/widgets/family_graph_canvas.dart';

void main() {
  test('lays out multi-generation tree with couples aligned and shared stems',
      () {
    const graph = FamilyGraph(
      treeId: 1,
      version: 5,
      focusMemberId: 3,
      direction: GraphDirection.family,
      depth: 3,
      nodes: [
        FamilyGraphNode(id: 1, fullName: 'Nguyễn Văn Tổ', birthYear: 1920),
        FamilyGraphNode(id: 2, fullName: 'Trần Thị Cụ', birthYear: 1924),
        FamilyGraphNode(id: 3, fullName: 'Nguyễn Văn Cha', birthYear: 1950),
        FamilyGraphNode(id: 4, fullName: 'Lê Thị Mẹ', birthYear: 1953),
        FamilyGraphNode(id: 5, fullName: 'Nguyễn Văn Con', birthYear: 1980),
        FamilyGraphNode(id: 6, fullName: 'Nguyễn Thị Em', birthYear: 1985),
      ],
      edges: [
        FamilyGraphEdge(
          id: 10,
          version: 1,
          fromMemberId: 1,
          toMemberId: 2,
          type: 'SPOUSE',
          partnershipState: 'ACTIVE',
        ),
        FamilyGraphEdge(
          id: 11,
          version: 1,
          fromMemberId: 1,
          toMemberId: 3,
          type: 'PARENT_CHILD',
        ),
        FamilyGraphEdge(
          id: 12,
          version: 1,
          fromMemberId: 2,
          toMemberId: 3,
          type: 'PARENT_CHILD',
        ),
        FamilyGraphEdge(
          id: 13,
          version: 1,
          fromMemberId: 3,
          toMemberId: 4,
          type: 'SPOUSE',
          partnershipState: 'DIVORCED',
        ),
        FamilyGraphEdge(
          id: 14,
          version: 1,
          fromMemberId: 3,
          toMemberId: 5,
          type: 'PARENT_CHILD',
          kind: 'BIOLOGICAL',
        ),
        FamilyGraphEdge(
          id: 15,
          version: 1,
          fromMemberId: 4,
          toMemberId: 5,
          type: 'PARENT_CHILD',
          kind: 'BIOLOGICAL',
        ),
        FamilyGraphEdge(
          id: 16,
          version: 1,
          fromMemberId: 3,
          toMemberId: 6,
          type: 'PARENT_CHILD',
          kind: 'ADOPTIVE',
        ),
      ],
      limitReached: false,
      hasMore: false,
      completeness: 'COMPLETE',
    );

    final layout = TreeLayoutEngine.layout(graph);

    expect(layout.generations.length, 3);
    expect(layout.generations[0].generation, 1);
    expect(layout.generations[1].generation, 2);
    expect(layout.generations[2].generation, 3);

    final n1 = layout.nodeById(1)!;
    final n2 = layout.nodeById(2)!;
    final n3 = layout.nodeById(3)!;
    final n4 = layout.nodeById(4)!;
    final n5 = layout.nodeById(5)!;

    // Couples sit on the exact same row (Y) and do not overlap horizontally.
    expect(n1.y, n2.y);
    expect(n3.y, n4.y);
    expect((n1.x - n2.x).abs(), greaterThanOrEqualTo(n1.width));
    // Children are strictly below their parents.
    expect(n3.y, greaterThan(n1.bottomY));
    expect(n5.y, greaterThan(n3.bottomY));
    expect(layout.focusNode?.node.id, 3);

    // 2 spouse connectors (one active, one divorced).
    expect(layout.spouseConnectors.length, 2);
    expect(
      layout.spouseConnectors.where((c) => c.isEnded).length,
      1,
    );

    // Child 3 (from couple 1+2) and Child 5 (from couple 3+4) deduplicate into 1 stem each,
    // plus Child 6 (single adoptive parent 3) => 3 parent-child connectors total.
    expect(layout.parentChildConnectors.length, 3);
    expect(
      layout.parentChildConnectors.where((c) => c.isAdoptive).length,
      1,
    );
  });

  test('handles empty graph and cyclic edges safely without hanging', () {
    const empty = FamilyGraph(
      treeId: 1,
      version: 0,
      direction: GraphDirection.family,
      depth: 3,
      nodes: [],
      edges: [],
      limitReached: false,
      hasMore: false,
      completeness: 'COMPLETE',
    );
    final emptyLayout = TreeLayoutEngine.layout(empty);
    expect(emptyLayout.nodes, isEmpty);
    expect(emptyLayout.generations, isEmpty);

    const cyclic = FamilyGraph(
      treeId: 1,
      version: 1,
      direction: GraphDirection.family,
      depth: 3,
      nodes: [
        FamilyGraphNode(id: 1, fullName: 'A'),
        FamilyGraphNode(id: 2, fullName: 'B'),
      ],
      edges: [
        FamilyGraphEdge(
          id: 1,
          version: 1,
          fromMemberId: 1,
          toMemberId: 2,
          type: 'PARENT_CHILD',
        ),
        FamilyGraphEdge(
          id: 2,
          version: 1,
          fromMemberId: 2,
          toMemberId: 1,
          type: 'PARENT_CHILD',
        ),
      ],
      limitReached: false,
      hasMore: false,
      completeness: 'COMPLETE',
    );
    final cyclicLayout = TreeLayoutEngine.layout(cyclic);
    expect(cyclicLayout.nodes.length, 2);
    expect(cyclicLayout.width, greaterThan(0));
    expect(cyclicLayout.height, greaterThan(0));
  });

  test(
      'centers children symmetrically under couple heart with no card overlaps',
      () {
    const graph = FamilyGraph(
      treeId: 1,
      version: 1,
      direction: GraphDirection.family,
      depth: 4,
      nodes: [
        FamilyGraphNode(
            id: 1, fullName: 'Trần Văn Đức', gender: 'MALE', birthYear: 1950),
        FamilyGraphNode(
            id: 2, fullName: 'Lê Thị Mai', gender: 'FEMALE', birthYear: 1952),
        FamilyGraphNode(
            id: 3, fullName: 'Trần Văn Hùng', gender: 'MALE', birthYear: 1968),
        FamilyGraphNode(
            id: 4, fullName: 'Trần Văn Bình', gender: 'MALE', birthYear: 1973),
        FamilyGraphNode(
            id: 5,
            fullName: 'Nguyễn Thị Lan',
            gender: 'FEMALE',
            birthYear: 1975),
        FamilyGraphNode(
            id: 6,
            fullName: 'Nguyễn Văn Phúc',
            gender: 'MALE',
            birthYear: 1948),
        FamilyGraphNode(
            id: 7, fullName: 'Vũ Thị Hương', gender: 'FEMALE', birthYear: 1951),
        FamilyGraphNode(
            id: 8, fullName: 'Trần Minh An', gender: 'MALE', birthYear: 2000),
        FamilyGraphNode(
            id: 9,
            fullName: 'Trần Minh Anh',
            gender: 'FEMALE',
            birthYear: 2004),
      ],
      edges: [
        FamilyGraphEdge(
            id: 1, version: 1, fromMemberId: 1, toMemberId: 2, type: 'SPOUSE'),
        FamilyGraphEdge(
            id: 2,
            version: 1,
            fromMemberId: 1,
            toMemberId: 3,
            type: 'PARENT_CHILD',
            role: 'FATHER'),
        FamilyGraphEdge(
            id: 3,
            version: 1,
            fromMemberId: 2,
            toMemberId: 3,
            type: 'PARENT_CHILD',
            role: 'MOTHER'),
        FamilyGraphEdge(
            id: 4,
            version: 1,
            fromMemberId: 1,
            toMemberId: 4,
            type: 'PARENT_CHILD',
            role: 'FATHER'),
        FamilyGraphEdge(
            id: 5,
            version: 1,
            fromMemberId: 2,
            toMemberId: 4,
            type: 'PARENT_CHILD',
            role: 'MOTHER'),
        FamilyGraphEdge(
            id: 6, version: 1, fromMemberId: 4, toMemberId: 5, type: 'SPOUSE'),
        FamilyGraphEdge(
            id: 7, version: 1, fromMemberId: 6, toMemberId: 7, type: 'SPOUSE'),
        FamilyGraphEdge(
            id: 8,
            version: 1,
            fromMemberId: 6,
            toMemberId: 5,
            type: 'PARENT_CHILD',
            role: 'FATHER'),
        FamilyGraphEdge(
            id: 9,
            version: 1,
            fromMemberId: 7,
            toMemberId: 5,
            type: 'PARENT_CHILD',
            role: 'MOTHER'),
        FamilyGraphEdge(
            id: 10,
            version: 1,
            fromMemberId: 4,
            toMemberId: 8,
            type: 'PARENT_CHILD',
            role: 'FATHER'),
        FamilyGraphEdge(
            id: 11,
            version: 1,
            fromMemberId: 5,
            toMemberId: 8,
            type: 'PARENT_CHILD',
            role: 'MOTHER'),
        FamilyGraphEdge(
            id: 12,
            version: 1,
            fromMemberId: 4,
            toMemberId: 9,
            type: 'PARENT_CHILD',
            role: 'FATHER'),
        FamilyGraphEdge(
            id: 13,
            version: 1,
            fromMemberId: 5,
            toMemberId: 9,
            type: 'PARENT_CHILD',
            role: 'MOTHER'),
      ],
      limitReached: false,
      hasMore: false,
      completeness: 'COMPLETE',
    );

    final layout = TreeLayoutEngine.layout(graph);

    // Every member drawn once + married daughter Nguyễn Thị Lan gets a reference
    // card under her own parents' household instead of a long crossing line.
    expect(layout.nodes.length, 9);
    expect(layout.references.length, 1);
    expect(layout.references.first.node.id, 5);
    expect(layout.references.first.relation, ReferenceRelation.spouse);

    // Couple 4+5's children (8 and 9) are centered right beneath their heart.
    final couple45 = layout.spouseConnectors
        .firstWhere((s) => s.fromMemberId == 4 && s.toMemberId == 5);
    expect(couple45.heart, isNotNull);
    final n8 = layout.nodeById(8)!;
    final n9 = layout.nodeById(9)!;
    final childrenMidX = (n8.centerX + n9.centerX) / 2;
    expect((childrenMidX - couple45.heart!.x).abs(), lessThanOrEqualTo(1.5));

    // No two cards (nodes + references) ever overlap.
    final rects = [
      for (final n in layout.nodes) (n.x, n.y, n.rightX, n.bottomY),
      for (final r in layout.references)
        (r.x, r.y, r.x + r.width, r.y + r.height),
    ];
    for (var i = 0; i < rects.length; i++) {
      for (var j = i + 1; j < rects.length; j++) {
        final a = rects[i];
        final b = rects[j];
        final overlaps =
            a.$1 < b.$3 && b.$1 < a.$3 && a.$2 < b.$4 && b.$2 < a.$4;
        expect(overlaps, isFalse, reason: 'Cards $i and $j overlap');
      }
    }

    // Founder-based generation numbers match Web logic.
    expect(layout.nodeById(1)!.numberedGeneration, 1);
    expect(layout.nodeById(2)!.numberedGeneration, 1);
    expect(layout.nodeById(4)!.numberedGeneration, 2);
    expect(layout.nodeById(5)!.numberedGeneration, 2);
    expect(layout.nodeById(8)!.numberedGeneration, 3);
    // In-law parents belong to a separate family line -> unnumbered on card.
    expect(layout.nodeById(6)!.numberedGeneration, isNull);
  });

  test('memberInitials extracts last two Vietnamese alphabetic initials', () {
    expect(memberInitials('Trần Văn Đức'), 'VĐ');
    expect(memberInitials('Lê Thị Mai'), 'TM');
    expect(memberInitials('Nguyễn Văn A (chi trưởng)'), 'VA');
    expect(memberInitials('An'), 'A');
  });
}
