import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/application/member_tools/member_tools_controller.dart';
import 'package:vietlineage_mobile/data/repositories/rest_member_tools_repository.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';
import 'package:vietlineage_mobile/domain/repositories/member_tools_repository.dart';

import 'api_client_test.dart' show MemoryStore;

void main() {
  test('album search validates clan and album media scope', () async {
    final requests = <RequestOptions>[];
    final repo = await _repo(requests, (request) {
      if (request.path.endsWith('/99')) {
        return {
          'id': 99,
          'clanId': 7,
          'assets': {
            'content': [
              {'id': 3, 'albumId': 8, 'mediaType': 'IMAGE'}
            ],
            'last': true,
          }
        };
      }
      return {
        'content': [
          {'id': 99, 'clanId': 7, 'name': 'Album', 'assetCount': 0},
        ],
        'last': true
      };
    });
    final albums = await repo.albums(7, 0, 'ảnh');
    expect(albums.items.single.id, 99);
    expect(requests.single.queryParameters['keyword'], 'ảnh');
    await expectLater(repo.albumMedia(7, 99, 0), throwsA(isA<AppFailure>()));
  });

  test('submits a website report with the web payload and stable request ID',
      () async {
    final requests = <RequestOptions>[];
    final repo = await _repo(
        requests,
        (_) => {
              'id': 4,
              'status': 'PENDING',
              'submittedAt': '2026-12-04T09:00:00',
            });
    final id = MemberToolsController.requestId();
    final receipt = await repo.submit(7, (
      requestId: id,
      reason: WebsiteReportReason.privacy,
      description: 'Thông tin cần kiểm tra',
      concernsOwner: false,
    ));
    expect(receipt.id, 4);
    expect(requests.single.path, '/clans/7/reports');
    expect(requests.single.data, {
      'requestId': id,
      'target': {'type': 'CLAN_WEBSITE'},
      'reasonCode': 'PRIVACY_CONCERN',
      'description': 'Thông tin cần kiểm tra',
      'concernsOwner': false,
    });
    expect(requests.single.headers['Authorization'], 'Bearer access');
  });

  test('uploads image bytes with signed headers and records the correct album',
      () async {
    final requests = <RequestOptions>[];
    final repo = await _repo(requests, (request) {
      if (request.path.endsWith('/presigned-upload-url')) {
        return {
          'uploadUrl': 'http://127.0.0.1:18080/storage/signed?signature=test',
          'publicUrl': 'http://127.0.0.1:18080/storage/photo.jpg',
          'httpMethod': 'PUT',
          'expiresAt':
              DateTime.now().add(const Duration(minutes: 5)).toIso8601String(),
          'requiredHeaders': {'Content-Type': 'image/jpeg'},
        };
      }
      return {'id': 9, 'albumId': 3};
    });
    final bytes = Uint8List.fromList([255, 216, 255, 217]);
    await repo.uploadPhoto(7, 3, (bytes: bytes, caption: 'Ảnh thử'));
    expect(requests[1].method, 'PUT');
    expect(requests[1].headers['Authorization'], isNull);
    expect(requests[1].followRedirects, isFalse);
    expect(requests[1].data, bytes);
    expect(requests[2].path, '/clans/7/media-assets');
    expect(requests[2].data['albumId'], 3);
  });
  test('member restoration permission uses a real forbidden response',
      () async {
    final requests = <RequestOptions>[];
    final repo = await _repo(requests, (_) => null);
    expect(await repo.canRestore(7), isFalse);
    expect(requests.single.path, '/clans/7/restoration-usage');
  });
}

Future<RestMemberToolsRepository> _repo(
  List<RequestOptions> requests,
  Object? Function(RequestOptions) respond,
) async {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'));
  addTearDown(dio.close);
  dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
    requests.add(request);
    final data = respond(request);
    final response = Response(
        requestOptions: request,
        statusCode: data == null ? 403 : 200,
        data: {'status': 200, 'data': data});
    if (data == null) {
      handler.reject(DioException.badResponse(
          statusCode: 403, requestOptions: request, response: response));
    } else {
      handler.resolve(response);
    }
  }));
  final api = ApiClient(MemoryStore(), dio: dio);
  await api.setSession(const TokenPair('access', 'refresh'));
  return RestMemberToolsRepository(api);
}
