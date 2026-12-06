import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/data/repositories/rest_genealogy_repository.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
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
