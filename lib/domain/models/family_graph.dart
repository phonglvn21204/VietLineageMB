enum GraphDirection {
  family('FAMILY'),
  ancestors('ANCESTORS'),
  descendants('DESCENDANTS');

  const GraphDirection(this.apiValue);
  final String apiValue;

  static GraphDirection fromApi(String? value) {
    for (final item in GraphDirection.values) {
      if (item.apiValue == value) {
        return item;
      }
    }
    return GraphDirection.family;
  }
}

class FamilyGraphNode {
  const FamilyGraphNode({
    required this.id,
    required this.fullName,
    this.gender,
    this.lifeStatus,
    this.birthYear,
    this.earliestBirth,
    this.latestBirth,
    this.earliestDeath,
    this.latestDeath,
    this.archived = false,
    this.mergedIntoId,
  });

  final int id;
  final String fullName;
  final String? gender;
  final String? lifeStatus;
  final int? birthYear;
  final String? earliestBirth;
  final String? latestBirth;
  final String? earliestDeath;
  final String? latestDeath;
  final bool archived;
  final int? mergedIntoId;

  int? get deathYear {
    final source = earliestDeath ?? latestDeath;
    if (source == null || source.length < 4) {
      return null;
    }
    return int.tryParse(source.substring(0, 4));
  }

  String get lifespanLabel {
    final birth = birthYear;
    final death = deathYear;
    if (birth != null && death != null) {
      return '$birth – $death';
    }
    if (birth != null && lifeStatus == 'DECEASED') {
      return '$birth – ?';
    }
    if (birth != null) {
      return '$birth';
    }
    if (death != null) {
      return '? – $death';
    }
    return '';
  }
}

class FamilyGraphEdge {
  const FamilyGraphEdge({
    required this.id,
    required this.version,
    required this.fromMemberId,
    required this.toMemberId,
    required this.type,
    this.kind,
    this.role,
    this.partnershipState,
    this.episode,
    this.assertedGenerations,
  });

  final int id;
  final int version;
  final int fromMemberId;
  final int toMemberId;
  final String type;
  final String? kind;
  final String? role;
  final String? partnershipState;
  final String? episode;
  final int? assertedGenerations;

  bool get isParentChild => type == 'PARENT_CHILD';
  bool get isPartnership => type == 'SPOUSE' || type == 'PARTNER';
  bool get isAdoptiveOrLegal => kind == 'ADOPTIVE' || kind == 'LEGAL';
  bool get isPartnershipEnded => const {
        'DIVORCED',
        'SEPARATED',
        'ENDED',
        'ANNULLED',
      }.contains(partnershipState);
}

class FamilyGraph {
  const FamilyGraph({
    required this.treeId,
    required this.version,
    this.focusMemberId,
    required this.direction,
    required this.depth,
    required this.nodes,
    required this.edges,
    required this.limitReached,
    required this.hasMore,
    required this.completeness,
  });

  final int treeId;
  final int version;
  final int? focusMemberId;
  final GraphDirection direction;
  final int depth;
  final List<FamilyGraphNode> nodes;
  final List<FamilyGraphEdge> edges;
  final bool limitReached;
  final bool hasMore;
  final String completeness;

  FamilyGraphNode? nodeById(int id) {
    for (final node in nodes) {
      if (node.id == id) {
        return node;
      }
    }
    return null;
  }

  List<FamilyGraphNode> parentsOf(int memberId) {
    final ids = <int>{};
    for (final edge in edges) {
      if (edge.isParentChild && edge.toMemberId == memberId) {
        ids.add(edge.fromMemberId);
      }
    }
    return nodes.where((node) => ids.contains(node.id)).toList(growable: false);
  }

  List<FamilyGraphNode> childrenOf(int memberId) {
    final ids = <int>{};
    for (final edge in edges) {
      if (edge.isParentChild && edge.fromMemberId == memberId) {
        ids.add(edge.toMemberId);
      }
    }
    return nodes.where((node) => ids.contains(node.id)).toList(growable: false);
  }

  List<FamilyGraphNode> partnersOf(int memberId) {
    final ids = <int>{};
    for (final edge in edges) {
      if (!edge.isPartnership) {
        continue;
      }
      if (edge.fromMemberId == memberId) {
        ids.add(edge.toMemberId);
      } else if (edge.toMemberId == memberId) {
        ids.add(edge.fromMemberId);
      }
    }
    return nodes.where((node) => ids.contains(node.id)).toList(growable: false);
  }
}
