import 'family_member_detail.dart';

enum FeedbackTargetType { member, relationship }

class FeedbackTarget {
  const FeedbackTarget.member(this.treeId, this.id, this.label)
      : type = FeedbackTargetType.member;
  const FeedbackTarget.relationship(this.treeId, this.id, this.label)
      : type = FeedbackTargetType.relationship;
  final FeedbackTargetType type;
  final int treeId, id;
  final String label;
  List<String> get reasons => type == FeedbackTargetType.member
      ? const [
          'PROFILE_INACCURACY',
          'DUPLICATE_PROFILE',
          'PRIVACY_CONCERN',
          'OTHER'
        ]
      : const [
          'RELATIONSHIP_INACCURACY',
          'INVALID_RELATIONSHIP',
          'PRIVACY_CONCERN',
          'OTHER'
        ];
}

class FeedbackReport {
  const FeedbackReport(
      {required this.id,
      required this.status,
      required this.submittedAt,
      this.targetType,
      this.description,
      this.note,
      this.outcome,
      this.reason,
      this.subject});
  final int id;
  final String status, submittedAt;
  final String? targetType, description, note, outcome, reason, subject;
  bool get waiting => status == 'PENDING' || status == 'REVIEWING';
}

class FeedbackProposal {
  const FeedbackProposal(
      {required this.id,
      required this.treeId,
      required this.status,
      required this.title,
      required this.action,
      this.description,
      this.targetId,
      this.proposerId,
      this.values = const {},
      this.expectedVersion});
  final int id, treeId;
  final int? targetId, proposerId, expectedVersion;
  final String status, title, action;
  final String? description;
  final Map<String, String?> values;
  bool get waiting => status == 'PENDING' || status == 'DRAFT';
}

/// Only reviewed suggestions; never a direct PATCH to a family member.
class MemberSuggestion {
  MemberSuggestion(this.member,
      {required this.name,
      required this.hometown,
      required this.biography,
      required this.reason});
  final FamilyMemberDetail member;
  final String name, hometown, biography, reason;
  Map<String, String?> get changes => {
        if (name.trim() != member.fullName) 'fullName': name.trim(),
        if (hometown.trim() != (member.hometown ?? ''))
          'hometown': hometown.trim().isEmpty ? null : hometown.trim(),
        if (biography.trim() != (member.biography ?? ''))
          'biography': biography.trim().isEmpty ? null : biography.trim(),
      };
  bool get valid =>
      !member.archived &&
      !member.erasurePending &&
      name.trim().isNotEmpty &&
      name.trim().length <= 255 &&
      hometown.trim().length <= 255 &&
      biography.trim().length <= 5000 &&
      reason.trim().isNotEmpty &&
      reason.trim().length <= 4000 &&
      changes.isNotEmpty;
}

class ProposalSubmissionUncertain implements Exception {
  const ProposalSubmissionUncertain();
}
