import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/data/repositories/rest_genealogy_repository.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/branch_graph.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';
import 'package:vietlineage_mobile/session_store/session_store.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

class _MemoryStore implements SessionStore {
  TokenPair? _tokens;
  @override
  Future<void> clear() async => _tokens = null;
  @override
  Future<TokenPair?> read() async => _tokens;
  @override
  Future<void> write(TokenPair tokens) async => _tokens = tokens;
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);
  final ({int status, Map<String, dynamic> body}) Function(RequestOptions)
      handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final reply = handler(options);
    return ResponseBody.fromString(
      jsonEncode(reply.body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: ['application/json']
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _envelope(Object? data, {int status = 200}) => {
      'status': status,
      'message': 'ok',
      'data': data,
    };

void main() {
  test(
      'branch graph bounds the overview and scopes expansion by tree and version',
      () async {
    var returnedTree = 7;
    var returnedVersion = 4;
    final adapter = _StubAdapter((request) {
      final branch = request.path.endsWith('/branches/12/graph');
      final member = request.path.endsWith('/branch-graph/members/8/expand');
      return (
        status: 200,
        body: _envelope({
          if (branch) 'branchId': 12,
          if (!branch &&
              !member &&
              !request.queryParameters.containsKey('afterRootId'))
            'nextRootAfterId': 10,
          'graph': {
            'treeId': returnedTree,
            'version': returnedVersion,
            if (member) 'focusMemberId': 8,
            'nodes': [
              {'id': 8, 'fullName': 'Nguyễn Văn A'}
            ],
            'edges': [],
          },
          'branches': [
            {
              'branchId': 12,
              'name': 'Chi trưởng',
              'rootMemberId': 8,
              'expandable': true,
            }
          ],
          if (member)
            'expansion': {
              'memberId': 8,
              'kind': 'CHILDREN',
              'afterRelationshipId': 0,
              'nextAfterRelationshipId': 17,
            },
        }),
      );
    });
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    dio.httpClientAdapter = adapter;
    final api = ApiClient(_MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('acc', 'ref'));
    final repo = RestGenealogyRepository(api);

    final overview = await repo.branchOverview(7);
    expect(overview.markers.single.id, 12);
    expect(overview.nextRootAfterId, 10);
    expect(adapter.requests[0].path, '/family-trees/7/branch-graph');
    expect(adapter.requests[0].queryParameters, {
      'depth': 2,
      'maxNodes': 100,
      'maxEdges': 200,
    });

    final next =
        await repo.branchOverview(7, afterRootId: 10, expectedVersion: 4);
    expect(next.nextRootAfterId, isNull);
    expect(adapter.requests[1].queryParameters, {
      'depth': 2,
      'maxNodes': 100,
      'maxEdges': 200,
      'afterRootId': 10,
      'expectedVersion': 4,
    });
    expect((await repo.branchGraph(7, 12, expectedVersion: 4)).branchId, 12);
    expect(adapter.requests[2].path, '/family-trees/7/branches/12/graph');
    expect(adapter.requests[2].queryParameters, {
      'depth': 2,
      'maxNodes': 100,
      'maxEdges': 200,
      'expectedVersion': 4,
    });
    const key = (memberId: 8, kind: BranchExpansionKind.children);
    final expanded = await repo.expandBranchMember(
      7,
      key,
      afterRelationshipId: 0,
      expectedVersion: 4,
    );
    expect(expanded.expansion?.nextAfterRelationshipId, 17);
    expect(adapter.requests[3].path,
        '/family-trees/7/branch-graph/members/8/expand');
    expect(adapter.requests[3].queryParameters, {
      'kind': 'CHILDREN',
      'afterRelationshipId': 0,
      'expectedVersion': 4,
      'limit': 25,
    });

    returnedVersion = 5;
    await expectLater(
      repo.branchGraph(7, 12, expectedVersion: 4),
      throwsA(isA<BranchGraphConflict>()),
    );
    returnedTree = 9;
    await expectLater(
      repo.branchOverview(7),
      throwsA(isA<BranchGraphAccessFailure>()),
    );
  });

  test('decodes graph and sends the exact kinship query', () async {
    final store = _MemoryStore();
    final adapter = _StubAdapter((options) {
      if (options.path == '/family-trees/7/graph') {
        return (
          status: 200,
          body: _envelope({
            'treeId': 7,
            'version': 4,
            'focusMemberId': 10,
            'direction': 'FAMILY',
            'depth': 3,
            'nodes': [
              {
                'id': 10,
                'fullName': 'Nguyễn Văn A',
                'gender': 'MALE',
                'lifeStatus': 'ALIVE',
                'birthYear': 1970,
                'archived': false,
              },
              {
                'id': 11,
                'fullName': 'Nguyễn Văn B',
                'gender': 'MALE',
                'lifeStatus': 'ALIVE',
                'birthYear': 1998,
                'archived': false,
              },
            ],
            'edges': [
              {
                'id': 50,
                'version': 1,
                'fromMemberId': 10,
                'toMemberId': 11,
                'type': 'PARENT_CHILD',
                'kind': 'BIOLOGICAL',
                'role': 'FATHER',
              },
            ],
            'limitReached': false,
            'hasMore': false,
            'completeness': 'COMPLETE',
          }),
        );
      }
      if (options.path == '/family-trees/7/kinship') {
        return (
          status: 200,
          body: _envelope({
            'treeId': 7,
            'graphVersion': 4,
            'fromMemberId': 11,
            'toMemberId': 10,
            'mode': 'FAMILY',
            'status': 'FOUND',
            'kinshipVocabulary': 'SOUTHERN',
            'kinshipJuniorAddress': 'CON',
            'relations': [
              {
                'type': 'PARENT_CHILD',
                'fromCallsTo': 'Ba',
                'toCallsFrom': 'Con trai',
                'fromToDescription': 'Cha ruột',
                'toFromDescription': 'Con trai ruột',
                'paths': [
                  {
                    'fromMembers': [11, 10],
                    'toMembers': [10],
                    'edgeIds': [50],
                    'temporalState': 'DEFINITELY_ACTIVE',
                  },
                ],
              },
            ],
            'pathNodes': [
              {'id': 10, 'fullName': 'Nguyễn Văn A', 'archived': false},
              {'id': 11, 'fullName': 'Nguyễn Văn B', 'archived': false},
            ],
            'limitReached': false,
          }),
        );
      }
      return (status: 404, body: _envelope(null, status: 404));
    });

    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com/api/v1'))
      ..httpClientAdapter = adapter;
    final api = ApiClient(store, dio: dio);
    await api.setSession(const TokenPair('acc', 'ref'));
    final repo = RestGenealogyRepository(api);

    final graph = await repo.graph(7, focusMemberId: 10);
    expect(graph.treeId, 7);
    expect(graph.nodes.length, 2);
    expect(graph.childrenOf(10).single.id, 11);

    final kinship = await repo.kinship(
      7,
      fromMemberId: 11,
      toMemberId: 10,
      vocabulary: 'SOUTHERN',
      juniorAddress: 'CON',
    );
    expect(kinship.relations.single.fromCallsTo, 'Ba');
    expect(
        adapter.requests[1].queryParameters['kinshipVocabulary'], 'SOUTHERN');
    expect(adapter.requests[1].queryParameters['kinshipJuniorAddress'], 'CON');
  });

  test('rejects mismatched treeId scope on graph and member detail', () async {
    final store = _MemoryStore();
    final adapter = _StubAdapter((options) {
      return (
        status: 200,
        body: _envelope({
          'treeId': 999,
          'version': 1,
          'direction': 'FAMILY',
          'depth': 3,
          'nodes': [],
          'edges': [],
          'limitReached': false,
          'hasMore': false,
          'completeness': 'COMPLETE',
        }),
      );
    });
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com/api/v1'))
      ..httpClientAdapter = adapter;
    final api = ApiClient(store, dio: dio);
    await api.setSession(const TokenPair('acc', 'ref'));
    final repo = RestGenealogyRepository(api);

    await expectLater(
      repo.graph(7),
      throwsA(
        isA<AppFailure>()
            .having((e) => e.message, 'message', AppStrings.scopeMismatch),
      ),
    );
  });
}
