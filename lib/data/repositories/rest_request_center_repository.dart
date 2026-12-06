import 'dart:convert';

import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../api_client/api_error.dart';
import '../../domain/failure.dart';
import '../../domain/models/family_member_detail.dart';
import '../../domain/models/family_tree.dart';
import '../../domain/models/page_data.dart';
import '../../domain/models/request_center.dart';
import '../../domain/repositories/request_center_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/json_reader.dart';
import 'rest_family_tree_repository.dart';
import 'rest_genealogy_repository.dart';

class RestRequestCenterRepository implements RequestCenterRepository {
  RestRequestCenterRepository(this.api, this.clanId)
      : _epoch = api.sessionEpoch;
  final ApiClient api;
  final int clanId, _epoch;
  @override
  bool get active => api.sessionEpoch == _epoch;
  void _require() => api.requireSessionEpoch(_epoch);

  Future<dynamic> _get(String path, {Map<String, dynamic>? query}) async {
    _require();
    final value = await api.get(path, query: query);
    _require();
    return value;
  }

  FeedbackReport _report(Map<String, dynamic> json, {bool queue = false}) {
    final content = json['submittedContent'];
    final submitted = content == null ? null : jsonObject(content);
    final target = submitted?['target'] ??
        (queue && json['contentAvailable'] == true ? json['target'] : null);
    final selector = target == null ? null : jsonObject(target);
    final review = json['review'];
    return FeedbackReport(
      id: positiveId(json, 'id'),
      status: requiredField<String>(json, 'status'),
      submittedAt: requiredField<String>(json, 'submittedAt'),
      targetType: selector == null ? null : optionalText(selector, 'type'),
      description:
          submitted == null ? null : optionalText(submitted, 'description'),
      reason: submitted == null ? null : optionalText(submitted, 'reasonCode'),
      note: review == null ? null : optionalText(jsonObject(review), 'note'),
      outcome: optionalText(json, 'outcomeCode'),
    );
  }

  @override
  Future<PageData<FeedbackReport>?> reports(int page,
      {bool queue = false}) async {
    final path =
        queue ? ApiEndpoints.clanReports(clanId) : ApiEndpoints.myReports;
    final Object? data;
    try {
      data = await _get(path, query: pageQuery(page));
    } on ApiError catch (error) {
      if (queue && (error.status == 403 || error.status == 404)) return null;
      rethrow;
    }
    final envelope = jsonObject(data);
    final raw = requiredField<List<dynamic>>(envelope, 'content');
    final values = <FeedbackReport>[];
    for (final item in raw) {
      final entry = jsonObject(item);
      final receipt = _report(entry, queue: queue);
      // The queue may intentionally redact another user's report.
      if (queue && entry['contentAvailable'] != true) {
        values.add(receipt);
        continue;
      }
      try {
        final detail = jsonObject(await _get(queue
            ? ApiEndpoints.clanReport(clanId, receipt.id)
            : ApiEndpoints.myReport(receipt.id)));
        final row = _report(detail);
        if (row.id != receipt.id) {
          throw const AppFailure(AppStrings.scopeMismatch);
        }
        // Display a member's name only when the member read is independently authorized.
        String? subject;
        final submitted = detail['submittedContent'];
        if (submitted != null) {
          final target = jsonObject(submitted)['target'];
          if (target != null) {
            final selector = jsonObject(target);
            if (selector['type'] == 'FAMILY_MEMBER' &&
                selector['treeId'] is int &&
                selector['memberId'] is int) {
              try {
                subject = (await _memberRead(
                        selector['treeId'] as int, selector['memberId'] as int))
                    .fullName;
              } on ApiError catch (error) {
                if (error.status != 403 && error.status != 404) rethrow;
              }
            }
          }
        }
        values.add(FeedbackReport(
            id: row.id,
            status: row.status,
            submittedAt: row.submittedAt,
            targetType: row.targetType,
            description: row.description,
            note: row.note,
            reason: row.reason,
            outcome: row.outcome,
            subject: subject));
      } on ApiError catch (error) {
        if (error.status != 403 && error.status != 404) rethrow;
        values.add(FeedbackReport(
            id: receipt.id,
            status: receipt.status,
            submittedAt: receipt.submittedAt));
      }
    }
    _require();
    return PageData(List.unmodifiable(values),
        last: requiredField<bool>(envelope, 'last'));
  }

  @override
  Future<PageData<FamilyTree>> trees(int page) async {
    _require();
    final result = await RestFamilyTreeRepository(api).trees(clanId, page);
    _require();
    return result;
  }

  Future<void> _treeScope(int treeId) async {
    _require();
    final tree = await RestGenealogyRepository(api).tree(treeId);
    _require();
    if (tree.clanId != clanId) throw const AppFailure(AppStrings.scopeMismatch);
  }

  @override
  Future<FamilyMemberDetail> member(int treeId, int id) async {
    await _treeScope(treeId);
    return _memberRead(treeId, id);
  }

  Future<FamilyMemberDetail> _memberRead(int treeId, int id) async {
    _require();
    final result = await RestGenealogyRepository(api).member(treeId, id);
    _require();
    return result;
  }

  FeedbackProposal _proposal(Map<String, dynamic> json, int treeId) {
    if (positiveId(json, 'treeId') != treeId) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    final values = <String, String?>{};
    int? version;
    final payload = optionalText(json, 'payloadJson');
    if (payload != null && json['action'] == 'PATCH_MEMBER') {
      try {
        final object = jsonObject(jsonDecode(payload));
        final rawVersion = object['expectedVersion'];
        if (rawVersion is int && rawVersion >= 0) version = rawVersion;
        for (final key in ['fullName', 'hometown', 'biography']) {
          if (object.containsKey(key)) values[key] = optionalText(object, key);
        }
      } on FormatException {
        throw const AppFailure(AppStrings.invalidResponse);
      }
    }
    return FeedbackProposal(
        id: positiveId(json, 'id'),
        treeId: treeId,
        status: requiredField<String>(json, 'status'),
        title: requiredField<String>(json, 'title'),
        action: optionalText(json, 'action') ?? '',
        description: optionalText(json, 'description'),
        targetId: json['targetId'] is int ? json['targetId'] as int : null,
        proposerId:
            json['proposerId'] is int ? json['proposerId'] as int : null,
        values: Map.unmodifiable(values),
        expectedVersion: version);
  }

  @override
  Future<PageData<FeedbackProposal>> proposals(int treeId, int page) async {
    await _treeScope(treeId);
    return decodePage(
        await _get(ApiEndpoints.treeProposals(treeId), query: pageQuery(page)),
        (json) => _proposal(json, treeId));
  }

  @override
  Future<void> submitReport(FeedbackTarget target, String reason,
      String description, String requestId) async {
    if (!target.reasons.contains(reason) ||
        description.trim().length < 10 ||
        description.trim().length > 4000) {
      throw const AppFailure(AppStrings.badRequest);
    }
    await _treeScope(target.treeId);
    try {
      final result =
          jsonObject(await api.post(ApiEndpoints.clanReports(clanId), {
        'requestId': requestId,
        'target': {
          'type': target.type == FeedbackTargetType.member
              ? 'FAMILY_MEMBER'
              : 'FAMILY_RELATIONSHIP',
          'treeId': target.treeId,
          if (target.type == FeedbackTargetType.member)
            'memberId': target.id
          else
            'relationshipId': target.id
        },
        'reasonCode': reason,
        'description': description.trim(),
        'concernsOwner': false,
      }));
      _require();
      positiveId(result, 'id');
    } on ApiError catch (error) {
      if (error.status == 404) {
        throw const AppFailure(AppStrings.reportTargetUnavailable);
      }
      rethrow;
    }
  }

  @override
  Future<void> propose(MemberSuggestion input) async {
    if (!input.valid) throw const AppFailure(AppStrings.badRequest);
    _require();
    final current = await member(input.member.familyTreeId, input.member.id);
    if (current.version != input.member.version ||
        current.archived ||
        current.erasurePending) {
      throw const AppFailure(AppStrings.conflict);
    }
    // Unlike reports, the proposal API has no idempotency key. Never replay a
    // request automatically, or allow a blind retry of an ambiguous mutation.
    try {
      final result = _proposal(
          jsonObject(
              await api.post(ApiEndpoints.treeProposals(current.familyTreeId), {
            'action': 'PATCH_MEMBER',
            'targetId': current.id,
            'title': AppStrings.feedbackProposalTitle,
            'description': input.reason.trim(),
            'payload': {'expectedVersion': current.version, ...input.changes},
          })),
          current.familyTreeId);
      _require();
      if (result.targetId != current.id || result.status != 'PENDING') {
        throw const ProposalSubmissionUncertain();
      }
    } on ApiError catch (error) {
      if (error.status == null || error.status! >= 500) {
        throw const ProposalSubmissionUncertain();
      }
      rethrow;
    } on AppFailure {
      throw const ProposalSubmissionUncertain();
    }
  }
}
