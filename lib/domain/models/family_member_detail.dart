import 'family_graph.dart';

class GenealogyDateValue {
  const GenealogyDateValue({
    required this.calendar,
    required this.precision,
    required this.qualifier,
    this.year,
    this.month,
    this.day,
    this.leapMonth,
    this.rangeStart,
    this.rangeEnd,
    this.rawText,
  });

  final String calendar;
  final String precision;
  final String qualifier;
  final int? year;
  final int? month;
  final int? day;
  final bool? leapMonth;
  final String? rangeStart;
  final String? rangeEnd;
  final String? rawText;

  bool get isYearOnly =>
      day == null &&
      month == null &&
      (year != null ||
          (rawText != null && RegExp(r'^\d{4}$').hasMatch(rawText!.trim())));

  String displayText() {
    if (rawText != null && rawText!.trim().isNotEmpty && year == null) {
      return rawText!.trim();
    }
    if (qualifier == 'RANGE' && (rangeStart != null || rangeEnd != null)) {
      return '${rangeStart ?? '?'} – ${rangeEnd ?? '?'}';
    }
    final parts = <String>[];
    if (day != null && month != null && year != null) {
      parts.add(
        '${day!.toString().padLeft(2, '0')}/${month!.toString().padLeft(2, '0')}/$year',
      );
    } else if (month != null && year != null) {
      parts.add('${month!.toString().padLeft(2, '0')}/$year');
    } else if (year != null) {
      parts.add('$year');
    } else if (rawText != null && rawText!.trim().isNotEmpty) {
      parts.add(rawText!.trim());
    }
    if (parts.isEmpty) {
      return '';
    }
    final prefix = switch (qualifier) {
      'APPROXIMATE' => 'Khoảng ',
      'BEFORE' => 'Trước ',
      'AFTER' => 'Sau ',
      _ => '',
    };
    final suffix = calendar == 'LUNAR'
        ? (leapMonth == true ? ' (Âm lịch nhuận)' : ' (Âm lịch)')
        : '';
    return '$prefix${parts.first}$suffix';
  }
}

class MemberAlias {
  const MemberAlias({
    this.id,
    this.nameType,
    required this.value,
    this.note,
  });

  final int? id;
  final String? nameType;
  final String value;
  final String? note;
}

class FamilyMemberDetail {
  const FamilyMemberDetail({
    required this.id,
    required this.version,
    required this.familyTreeId,
    required this.fullName,
    this.gender,
    required this.lifeStatus,
    required this.visibility,
    this.birthDate,
    this.deathDate,
    this.deathAnniversary,
    this.dateOfBirth,
    this.dateOfDeath,
    this.biography,
    this.hometown,
    this.avatarUrl,
    this.generationLevel,
    this.unknownName = false,
    this.archived = false,
    this.erasurePending = false,
    this.directIdentifiersRemoved = false,
    this.mergedIntoId,
    this.names = const [],
  });

  final int id;
  final int version;
  final int familyTreeId;
  final String fullName;
  final String? gender;
  final String lifeStatus;
  final String visibility;
  final GenealogyDateValue? birthDate;
  final GenealogyDateValue? deathDate;
  final GenealogyDateValue? deathAnniversary;
  final String? dateOfBirth;
  final String? dateOfDeath;
  final String? biography;
  final String? hometown;
  final String? avatarUrl;
  final int? generationLevel;
  final bool unknownName;
  final bool archived;
  final bool erasurePending;
  final bool directIdentifiersRemoved;
  final int? mergedIntoId;
  final List<MemberAlias> names;

  bool get birthDateIsYearOnly {
    if (birthDate != null) {
      return birthDate!.isYearOnly;
    }
    final raw = dateOfBirth?.trim();
    return raw != null && RegExp(r'^\d{4}$').hasMatch(raw);
  }

  bool get deathDateIsYearOnly {
    if (deathDate != null) {
      return deathDate!.isYearOnly;
    }
    final raw = dateOfDeath?.trim();
    return raw != null && RegExp(r'^\d{4}$').hasMatch(raw);
  }

  String? get formattedBirthDate {
    final text = birthDate?.displayText();
    if (text != null && text.isNotEmpty) {
      return text;
    }
    return dateOfBirth;
  }

  String? get formattedDeathDate {
    final text = deathDate?.displayText();
    if (text != null && text.isNotEmpty) {
      return text;
    }
    return dateOfDeath;
  }

  String? get formattedDeathAnniversary {
    final text = deathAnniversary?.displayText();
    if (text != null && text.isNotEmpty) {
      return text;
    }
    return null;
  }
}

class MemberSearchItem {
  const MemberSearchItem({
    required this.id,
    required this.fullName,
    this.gender,
    this.birthYear,
    this.lifeStatus,
    this.hometown,
    this.avatarUrl,
    this.archived = false,
    this.matchedBy,
  });

  final int id;
  final String fullName;
  final String? gender;
  final int? birthYear;
  final String? lifeStatus;
  final String? hometown;
  final String? avatarUrl;
  final bool archived;
  final String? matchedBy;
}

class MemberSearchPageData {
  const MemberSearchPageData({
    required this.items,
    required this.pageNumber,
    required this.last,
    this.totalElements,
    this.completeness,
  });

  final List<MemberSearchItem> items;
  final int pageNumber;
  final bool last;
  final int? totalElements;
  final String? completeness;
}

class KinshipPath {
  const KinshipPath({
    this.commonAncestorId,
    required this.fromMembers,
    required this.toMembers,
    required this.edgeIds,
    required this.temporalState,
  });

  final int? commonAncestorId;
  final List<int> fromMembers;
  final List<int> toMembers;
  final List<int> edgeIds;
  final String temporalState;
}

class KinshipRelation {
  const KinshipRelation({
    required this.type,
    this.basis,
    this.fromCallsTo,
    this.toCallsFrom,
    this.fromToDescription,
    this.toFromDescription,
    this.fromUp,
    this.toUp,
    this.cousinDegree,
    this.removed,
    this.commonAncestorIds = const [],
    this.paths = const [],
    this.fromSide,
    this.toSide,
    this.missingFacts = const [],
    this.temporalState,
  });

  final String type;
  final String? basis;
  final String? fromCallsTo;
  final String? toCallsFrom;
  final String? fromToDescription;
  final String? toFromDescription;
  final int? fromUp;
  final int? toUp;
  final int? cousinDegree;
  final int? removed;
  final List<int> commonAncestorIds;
  final List<KinshipPath> paths;
  final String? fromSide;
  final String? toSide;
  final List<String> missingFacts;
  final String? temporalState;
}

class KinshipResult {
  const KinshipResult({
    required this.treeId,
    required this.graphVersion,
    required this.fromMemberId,
    required this.toMemberId,
    required this.mode,
    required this.status,
    this.message,
    this.kinshipVocabulary,
    this.kinshipJuniorAddress,
    required this.relations,
    required this.pathNodes,
    required this.limitReached,
  });

  final int treeId;
  final int graphVersion;
  final int fromMemberId;
  final int toMemberId;
  final String mode;
  final String status;
  final String? message;
  final String? kinshipVocabulary;
  final String? kinshipJuniorAddress;
  final List<KinshipRelation> relations;
  final List<FamilyGraphNode> pathNodes;
  final bool limitReached;

  FamilyGraphNode? nodeById(int id) {
    for (final node in pathNodes) {
      if (node.id == id) {
        return node;
      }
    }
    return null;
  }
}

class SourceEvidence {
  const SourceEvidence({
    required this.id,
    required this.version,
    this.memberId,
    required this.title,
    this.description,
    this.sourceType,
    this.sourceUrl,
    required this.visibility,
    this.fileState,
    this.relationshipIds = const [],
  });

  final int id;
  final int version;
  final int? memberId;
  final String title;
  final String? description;
  final String? sourceType;
  final String? sourceUrl;
  final String visibility;
  final String? fileState;
  final List<int> relationshipIds;

  bool get hasVerifiedFile =>
      fileState == 'VERIFIED' ||
      fileState == 'UPLOADED' ||
      fileState == 'READY';
}

class EvidenceDownloadLink {
  const EvidenceDownloadLink({
    required this.url,
    required this.httpMethod,
    this.expiresAt,
    this.evidenceVersion,
  });

  final String url;
  final String httpMethod;
  final String? expiresAt;
  final int? evidenceVersion;
}
