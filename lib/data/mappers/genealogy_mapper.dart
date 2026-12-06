import '../../domain/failure.dart';
import '../../domain/models/family_graph.dart';
import '../../domain/models/family_member_detail.dart';
import '../../shared_ui/constants/app_strings.dart';
import 'json_reader.dart';

int _optionalInt(Map<String, dynamic> json, String key, {int fallback = 0}) {
  final value = json[key];
  if (value == null) {
    return fallback;
  }
  if (value is int) {
    return value;
  }
  throw const AppFailure(AppStrings.invalidResponse);
}

int? _nullableInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is int) {
    return value;
  }
  throw const AppFailure(AppStrings.invalidResponse);
}

bool _optionalBool(Map<String, dynamic> json, String key,
    {bool fallback = false}) {
  final value = json[key];
  if (value == null) {
    return fallback;
  }
  if (value is bool) {
    return value;
  }
  throw const AppFailure(AppStrings.invalidResponse);
}

List<int> _intList(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return const <int>[];
  }
  if (value is! List<dynamic>) {
    throw const AppFailure(AppStrings.invalidResponse);
  }
  final out = <int>[];
  for (final item in value) {
    if (item is! int) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    out.add(item);
  }
  return List<int>.unmodifiable(out);
}

List<String> _stringList(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return const <String>[];
  }
  if (value is! List<dynamic>) {
    throw const AppFailure(AppStrings.invalidResponse);
  }
  final out = <String>[];
  for (final item in value) {
    if (item is! String) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    out.add(item);
  }
  return List<String>.unmodifiable(out);
}

FamilyGraphNode decodeGraphNode(Map<String, dynamic> json) {
  return FamilyGraphNode(
    id: positiveId(json, 'id'),
    fullName: requiredField<String>(json, 'fullName'),
    gender: optionalText(json, 'gender'),
    lifeStatus: optionalText(json, 'lifeStatus'),
    birthYear: _nullableInt(json, 'birthYear'),
    earliestBirth: optionalText(json, 'earliestBirth'),
    latestBirth: optionalText(json, 'latestBirth'),
    earliestDeath: optionalText(json, 'earliestDeath'),
    latestDeath: optionalText(json, 'latestDeath'),
    archived: _optionalBool(json, 'archived'),
    mergedIntoId: _nullableInt(json, 'mergedIntoId'),
  );
}

FamilyGraphEdge decodeGraphEdge(Map<String, dynamic> json) {
  return FamilyGraphEdge(
    id: positiveId(json, 'id'),
    version: _optionalInt(json, 'version'),
    fromMemberId: positiveId(json, 'fromMemberId'),
    toMemberId: positiveId(json, 'toMemberId'),
    type: requiredField<String>(json, 'type'),
    kind: optionalText(json, 'kind'),
    role: optionalText(json, 'role'),
    partnershipState: optionalText(json, 'partnershipState'),
    episode: optionalText(json, 'episode'),
    assertedGenerations: _nullableInt(json, 'assertedGenerations'),
  );
}

FamilyGraph decodeFamilyGraph(Map<String, dynamic> json) {
  final rawNodes = requiredField<List<dynamic>>(json, 'nodes');
  final rawEdges = requiredField<List<dynamic>>(json, 'edges');
  return FamilyGraph(
    treeId: positiveId(json, 'treeId'),
    version: _optionalInt(json, 'version'),
    focusMemberId: _nullableInt(json, 'focusMemberId'),
    direction: GraphDirection.fromApi(optionalText(json, 'direction')),
    depth: _optionalInt(json, 'depth', fallback: 3),
    nodes: List<FamilyGraphNode>.unmodifiable(
      rawNodes.map((item) => decodeGraphNode(jsonObject(item))),
    ),
    edges: List<FamilyGraphEdge>.unmodifiable(
      rawEdges.map((item) => decodeGraphEdge(jsonObject(item))),
    ),
    limitReached: _optionalBool(json, 'limitReached'),
    hasMore: _optionalBool(json, 'hasMore'),
    completeness: optionalText(json, 'completeness') ?? 'COMPLETE',
  );
}

GenealogyDateValue? decodeGenealogyDate(Object? value) {
  if (value == null) {
    return null;
  }
  final json = jsonObject(value);
  return GenealogyDateValue(
    calendar: optionalText(json, 'calendar') ?? 'UNSPECIFIED',
    precision: optionalText(json, 'precision') ?? 'UNKNOWN',
    qualifier: optionalText(json, 'qualifier') ?? 'UNKNOWN',
    year: _nullableInt(json, 'year'),
    month: _nullableInt(json, 'month'),
    day: _nullableInt(json, 'day'),
    leapMonth: json['leapMonth'] is bool ? json['leapMonth'] as bool : null,
    rangeStart: optionalText(json, 'rangeStart'),
    rangeEnd: optionalText(json, 'rangeEnd'),
    rawText: optionalText(json, 'rawText'),
  );
}

MemberAlias decodeMemberAlias(Map<String, dynamic> json) {
  return MemberAlias(
    id: _nullableInt(json, 'id'),
    nameType: optionalText(json, 'nameType'),
    value: requiredField<String>(json, 'value'),
    note: optionalText(json, 'sourceNote'),
  );
}

FamilyMemberDetail decodeMemberDetail(Map<String, dynamic> json) {
  final rawNames = json['names'];
  final aliases = <MemberAlias>[];
  if (rawNames is List<dynamic>) {
    for (final item in rawNames) {
      aliases.add(decodeMemberAlias(jsonObject(item)));
    }
  }
  return FamilyMemberDetail(
    id: positiveId(json, 'id'),
    version: _optionalInt(json, 'version'),
    familyTreeId: positiveId(json, 'familyTreeId'),
    fullName: requiredField<String>(json, 'fullName'),
    gender: optionalText(json, 'gender'),
    lifeStatus: optionalText(json, 'lifeStatus') ?? 'UNKNOWN',
    visibility: optionalText(json, 'visibility') ?? 'MEMBERS_ONLY',
    birthDate: decodeGenealogyDate(json['birthDate']),
    deathDate: decodeGenealogyDate(json['deathDate']),
    deathAnniversary: decodeGenealogyDate(json['deathAnniversary']),
    dateOfBirth: optionalText(json, 'dateOfBirth'),
    dateOfDeath: optionalText(json, 'dateOfDeath'),
    biography: optionalText(json, 'biography'),
    hometown: optionalText(json, 'hometown'),
    avatarUrl: optionalText(json, 'avatarUrl'),
    generationLevel: _nullableInt(json, 'generationLevel'),
    unknownName: _optionalBool(json, 'unknownName'),
    archived: _optionalBool(json, 'archived'),
    erasurePending: _optionalBool(json, 'erasurePending'),
    directIdentifiersRemoved: _optionalBool(json, 'directIdentifiersRemoved'),
    mergedIntoId: _nullableInt(json, 'mergedIntoId'),
    names: List<MemberAlias>.unmodifiable(aliases),
  );
}

MemberSearchItem decodeMemberSearchItem(Map<String, dynamic> json) {
  return MemberSearchItem(
    id: positiveId(json, 'id'),
    fullName: requiredField<String>(json, 'fullName'),
    gender: optionalText(json, 'gender'),
    birthYear: _nullableInt(json, 'birthYear'),
    lifeStatus: optionalText(json, 'lifeStatus'),
    hometown: optionalText(json, 'hometown'),
    avatarUrl: optionalText(json, 'avatarUrl'),
    archived: _optionalBool(json, 'archived'),
    matchedBy: optionalText(json, 'matchedBy'),
  );
}

MemberSearchPageData decodeMemberSearchPage(Map<String, dynamic> json) {
  final content = requiredField<List<dynamic>>(json, 'content');
  final rawLast = json['last'];
  return MemberSearchPageData(
    items: List<MemberSearchItem>.unmodifiable(
      content.map((item) => decodeMemberSearchItem(jsonObject(item))),
    ),
    pageNumber: _optionalInt(json, 'pageNumber'),
    last: rawLast is bool ? rawLast : true,
    totalElements: _nullableInt(json, 'totalElements') ??
        _nullableInt(json, 'scopedTotalElements'),
    completeness: optionalText(json, 'completeness'),
  );
}

KinshipPath decodeKinshipPath(Map<String, dynamic> json) {
  return KinshipPath(
    commonAncestorId: _nullableInt(json, 'commonAncestorId'),
    fromMembers: _intList(json, 'fromMembers'),
    toMembers: _intList(json, 'toMembers'),
    edgeIds: _intList(json, 'edgeIds'),
    temporalState: optionalText(json, 'temporalState') ?? 'NOT_APPLICABLE',
  );
}

KinshipRelation decodeKinshipRelation(Map<String, dynamic> json) {
  final rawPaths = json['paths'];
  final paths = <KinshipPath>[];
  if (rawPaths is List<dynamic>) {
    for (final item in rawPaths) {
      paths.add(decodeKinshipPath(jsonObject(item)));
    }
  }
  return KinshipRelation(
    type: requiredField<String>(json, 'type'),
    basis: optionalText(json, 'basis'),
    fromCallsTo: optionalText(json, 'fromCallsTo'),
    toCallsFrom: optionalText(json, 'toCallsFrom'),
    fromToDescription: optionalText(json, 'fromToDescription'),
    toFromDescription: optionalText(json, 'toFromDescription'),
    fromUp: _nullableInt(json, 'fromUp'),
    toUp: _nullableInt(json, 'toUp'),
    cousinDegree: _nullableInt(json, 'cousinDegree'),
    removed: _nullableInt(json, 'removed'),
    commonAncestorIds: _intList(json, 'commonAncestorIds'),
    paths: List<KinshipPath>.unmodifiable(paths),
    fromSide: optionalText(json, 'fromSide'),
    toSide: optionalText(json, 'toSide'),
    missingFacts: _stringList(json, 'missingFacts'),
    temporalState: optionalText(json, 'temporalState'),
  );
}

KinshipResult decodeKinshipResult(Map<String, dynamic> json) {
  final rawRelations = requiredField<List<dynamic>>(json, 'relations');
  final rawPathNodes = requiredField<List<dynamic>>(json, 'pathNodes');
  return KinshipResult(
    treeId: positiveId(json, 'treeId'),
    graphVersion: _optionalInt(json, 'graphVersion'),
    fromMemberId: positiveId(json, 'fromMemberId'),
    toMemberId: positiveId(json, 'toMemberId'),
    mode: optionalText(json, 'mode') ?? 'FAMILY',
    status: optionalText(json, 'status') ?? 'UNKNOWN',
    message: optionalText(json, 'message'),
    kinshipVocabulary: optionalText(json, 'kinshipVocabulary'),
    kinshipJuniorAddress: optionalText(json, 'kinshipJuniorAddress'),
    relations: List<KinshipRelation>.unmodifiable(
      rawRelations.map((item) => decodeKinshipRelation(jsonObject(item))),
    ),
    pathNodes: List<FamilyGraphNode>.unmodifiable(
      rawPathNodes.map((item) => decodeGraphNode(jsonObject(item))),
    ),
    limitReached: _optionalBool(json, 'limitReached'),
  );
}

SourceEvidence decodeSourceEvidence(Map<String, dynamic> json) {
  return SourceEvidence(
    id: positiveId(json, 'id'),
    version: _optionalInt(json, 'version'),
    memberId: _nullableInt(json, 'memberId'),
    title: requiredField<String>(json, 'title'),
    description: optionalText(json, 'description'),
    sourceType: optionalText(json, 'sourceType'),
    sourceUrl: optionalText(json, 'sourceUrl'),
    visibility: optionalText(json, 'visibility') ?? 'MEMBERS_ONLY',
    fileState: optionalText(json, 'fileState'),
    relationshipIds: _intList(json, 'relationshipIds'),
  );
}

EvidenceDownloadLink decodeEvidenceDownload(Map<String, dynamic> json) {
  final url = requiredField<String>(json, 'url');
  final uri = Uri.tryParse(url);
  if (uri == null || !['http', 'https'].contains(uri.scheme)) {
    throw const AppFailure(AppStrings.invalidResponse);
  }
  return EvidenceDownloadLink(
    url: url,
    httpMethod: optionalText(json, 'httpMethod') ?? 'GET',
    expiresAt: optionalText(json, 'expiresAt'),
    evidenceVersion: _nullableInt(json, 'evidenceVersion'),
  );
}
