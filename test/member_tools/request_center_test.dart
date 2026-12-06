import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/member_tools/feedback_action_controller.dart';
import 'package:vietlineage_mobile/application/member_tools/request_center_controller.dart';
import 'package:vietlineage_mobile/data/repositories/rest_request_center_repository.dart';
import 'package:vietlineage_mobile/domain/models/family_member_detail.dart';
import 'package:vietlineage_mobile/domain/models/request_center.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';
import '../support/stub_api.dart';

const _tree = {'id': 3, 'clanId': 7, 'name': 'Gia phả'};
const _member = {
  'id': 8,
  'version': 2,
  'familyTreeId': 3,
  'fullName': 'Nguyễn Văn A',
  'hometown': 'Huế',
  'lifeStatus': 'ALIVE',
  'visibility': 'MEMBERS_ONLY'
};
const _receipt = {
  'id': 10,
  'status': 'PENDING',
  'submittedAt': '2026-12-06T00:00:00Z'
};
const _proposal = {
  'id': 12,
  'treeId': 3,
  'targetId': 8,
  'proposerId': 1,
  'status': 'PENDING',
  'title': 'Đề xuất',
  'action': 'PATCH_MEMBER',
  'payloadJson': '{"expectedVersion":2,"hometown":"Đà Nẵng"}'
};
const _otherProposal = {
  'id': 13,
  'treeId': 3,
  'targetId': 8,
  'proposerId': 2,
  'status': 'APPROVED',
  'title': 'Đề xuất khác',
  'action': 'PATCH_MEMBER'
};

void main() {
  test(
      'request center uses real endpoints, filters own proposals and hides denied queue',
      () async {
    final requests = <RequestOptions>[];
    final api = await stubApi(
        requests,
        (r) => switch (r.path) {
              '/reports/me' => const StubReply(200, data: {
                  'content': [_receipt],
                  'last': true
                }),
              '/reports/me/10' => const StubReply(200, data: {
                  ..._receipt,
                  'submittedContent': {
                    'target': {
                      'type': 'FAMILY_MEMBER',
                      'treeId': 3,
                      'memberId': 8
                    },
                    'description': 'Thông tin chưa chính xác',
                    'reasonCode': 'PROFILE_INACCURACY'
                  }
                }),
              '/clans/7/reports' => const StubReply(403),
              '/family-trees' => const StubReply(200, data: {
                  'content': [_tree],
                  'last': true
                }),
              '/family-trees/3' => const StubReply(200, data: _tree),
              '/family-trees/3/proposals' => const StubReply(200, data: {
                  'content': [_proposal, _otherProposal],
                  'last': true
                }),
              '/family-members/8' => const StubReply(200, data: _member),
              _ => const StubReply(404),
            });
    final c =
        RequestCenterController(RestRequestCenterRepository(api, 7), userId: 1);
    addTearDown(c.dispose);
    await c.open();
    expect(c.reportsError, isNull);
    expect(c.proposalsError, isNull);
    expect(c.queueAllowed, isFalse);
    expect(c.mine.single.subject, 'Nguyễn Văn A');
    expect(c.reportMatches(c.mine.single, 'nguyen van a', 'PENDING'), isTrue);
    expect(c.proposals.map((p) => p.id), [12]);
    expect(c.waitingCount, 2);
    expect(c.resolvedCount, 0);
  });

  test('redacted clan queue never requests restricted detail', () async {
    final requests = <RequestOptions>[];
    final api = await stubApi(
        requests,
        (_) => const StubReply(200, data: {
              'content': [
                {
                  ..._receipt,
                  'contentAvailable': false,
                  'target': {'type': 'FAMILY_MEMBER'}
                }
              ],
              'last': true,
            }));
    final result =
        await RestRequestCenterRepository(api, 7).reports(0, queue: true);
    expect(result!.items.single.targetType, isNull);
    expect(result.items.single.description, isNull);
    expect(requests.map((r) => r.path), ['/clans/7/reports']);
  });

  test('member and relationship reports use exact target and preserve retry ID',
      () async {
    final requests = <RequestOptions>[];
    var attempts = 0;
    final api = await stubApi(requests, (r) {
      if (r.path == '/family-trees/3') return const StubReply(200, data: _tree);
      if (r.path == '/clans/7/reports') {
        attempts++;
        return attempts == 1
            ? const StubReply(503)
            : const StubReply(201, data: _receipt);
      }
      return const StubReply(404);
    });
    final c = FeedbackActionController(RestRequestCenterRepository(api, 7));
    addTearDown(c.dispose);
    const target = FeedbackTarget.member(3, 8, 'Member');
    expect(
        await c.submitReport(
            target, 'PROFILE_INACCURACY', 'Thông tin cần kiểm tra'),
        isFalse);
    expect(
        await c.submitReport(
            target, 'PROFILE_INACCURACY', 'Thông tin cần kiểm tra'),
        isTrue);
    final posts = requests.where((r) => r.method == 'POST').toList();
    expect(posts.first.data['requestId'], posts.last.data['requestId']);
    expect(posts.last.data['target'],
        {'type': 'FAMILY_MEMBER', 'treeId': 3, 'memberId': 8});
    await RestRequestCenterRepository(api, 7).submitReport(
        const FeedbackTarget.relationship(3, 20, 'Relation'),
        'RELATIONSHIP_INACCURACY',
        'Thông tin cần kiểm tra',
        '7e12ee15-7a56-4a43-8e74-b9218ddac137');
    expect(requests.last.data['target'],
        {'type': 'FAMILY_RELATIONSHIP', 'treeId': 3, 'relationshipId': 20});
  });

  test('member suggestion sends changed fields and version, not a direct patch',
      () async {
    final requests = <RequestOptions>[];
    final api = await stubApi(
        requests,
        (r) => switch (r.path) {
              '/family-trees/3' => const StubReply(200, data: _tree),
              '/family-members/8' => const StubReply(200, data: _member),
              '/family-trees/3/proposals' =>
                const StubReply(201, data: _proposal),
              _ => const StubReply(404),
            });
    final repo = RestRequestCenterRepository(api, 7);
    final member = await repo.member(3, 8);
    final suggestion = MemberSuggestion(member,
        name: member.fullName,
        hometown: 'Đà Nẵng',
        biography: '',
        reason: 'Bổ sung quê quán');
    await repo.propose(suggestion);
    expect(requests.last.method, 'POST');
    expect(requests.last.path, '/family-trees/3/proposals');
    expect(requests.last.data['payload'],
        {'expectedVersion': 2, 'hometown': 'Đà Nẵng'});
    expect(requests.where((r) => r.method == 'PATCH'), isEmpty);
  });

  test('uncertain proposal blocks blind replay', () async {
    final requests = <RequestOptions>[];
    final api = await stubApi(
        requests,
        (r) => switch (r.path) {
              '/family-trees/3' => const StubReply(200, data: _tree),
              '/family-members/8' => const StubReply(200, data: _member),
              '/family-trees/3/proposals' => const StubReply(503),
              _ => const StubReply(404),
            });
    final c = FeedbackActionController(RestRequestCenterRepository(api, 7));
    addTearDown(c.dispose);
    const member = FamilyMemberDetail(
        id: 8,
        version: 2,
        familyTreeId: 3,
        fullName: 'Nguyễn Văn A',
        hometown: 'Huế',
        lifeStatus: 'ALIVE',
        visibility: 'MEMBERS_ONLY');
    final suggestion = MemberSuggestion(member,
        name: member.fullName,
        hometown: 'Đà Nẵng',
        biography: '',
        reason: 'Sửa quê quán');
    expect(await c.submitProposal(suggestion), isFalse);
    expect(c.error, AppStrings.feedbackSubmitUncertain);
    expect(c.uncertain, isTrue);
    expect(await c.submitProposal(suggestion), isFalse);
    expect(requests.where((r) => r.method == 'POST'), hasLength(1));
  });
}
