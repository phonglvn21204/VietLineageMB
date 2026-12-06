import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/api_client/api_error.dart';
import 'package:vietlineage_mobile/application/member_tools/member_tools_controller.dart';
import 'package:vietlineage_mobile/data/repositories/rest_member_tools_repository.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/restoration.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';
import 'package:vietlineage_mobile/domain/repositories/member_tools_repository.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

import 'api_client_test.dart' show MemoryStore;
import 'support/stub_api.dart';

void main() {
  test('public library explains when website sharing is unavailable', () {
    final request = RequestOptions(path: '/public/clan-websites/ho-le/albums');
    final response = Response(
      requestOptions: request,
      statusCode: 503,
      data: {'errorCode': 'WEBSITE_SHARING_UNAVAILABLE'},
    );
    final error = ApiError.fromDio(DioException.badResponse(
      statusCode: 503,
      requestOptions: request,
      response: response,
    ));
    expect(error.message, AppStrings.websiteSharingUnavailable);
  });

  test('public album reads omit member credentials and reject wrong album',
      () async {
    final requests = <RequestOptions>[];
    final repo = await _repo(requests, (request) {
      if (request.path.endsWith('/albums')) {
        return [
          {'id': 9, 'name': 'Album công khai'}
        ];
      }
      return {
        'id': request.path.endsWith('/9') ? 9 : 8,
        'images': {
          'content': [
            {'id': 3, 'url': 'https://storage.example.test/photo.jpg'}
          ],
          'last': true,
        },
      };
    });
    final albums = await repo.publicAlbums('ho-le');
    final images = await repo.publicAlbum('ho-le', albums.items.single.id, 1);
    expect(images.items.single.url?.host, 'storage.example.test');
    expect(requests.first.path, '/public/clan-websites/ho-le/albums');
    expect(requests[1].queryParameters, {'page': 1});
    expect(
        requests.every((request) => request.headers['Authorization'] == null),
        isTrue);
    await expectLater(
        repo.publicAlbum('ho-le', 10, 0), throwsA(isA<AppFailure>()));
  });

  test('loads the member report conclusion from BE', () async {
    final requests = <RequestOptions>[];
    final repo = await _repo(
        requests,
        (_) => {
              'id': 4,
              'status': 'RESOLVED',
              'submittedAt': '2026-12-04T09:00:00Z',
              'outcomeCode': 'ACTION_VERIFIED',
              'submittedContent': {'description': 'Nội dung cá nhân'},
              'review': {'note': 'Ghi chú'},
            });
    final detail = await repo.report(4);
    expect(detail.outcomeCode, 'ACTION_VERIFIED');
    expect(detail.note, 'Ghi chú');
    expect(requests.single.path, '/reports/me/4');
  });

  test('restoration verifies upload then reuses the same admission key',
      () async {
    final requests = <RequestOptions>[];
    final repo = await _repo(requests, (request) {
      if (request.path.endsWith('/restoration-usage')) {
        return {'limit': 5, 'consumed': 2, 'reserved': 1, 'remaining': 2};
      }
      if (request.path.endsWith('/restoration-uploads')) {
        return {
          'uploadId': 8,
          'version': 0,
          'status': 'PENDING',
          'file': {
            'url': 'http://127.0.0.1:18080/storage/signed',
            'httpMethod': 'PUT',
            'expiresAt': DateTime.now()
                .add(const Duration(minutes: 5))
                .toIso8601String(),
            'requiredHeaders': {'Content-Type': 'image/jpeg'},
          },
        };
      }
      if (request.path.endsWith('/finalize')) {
        return {'uploadId': 8, 'version': 2, 'status': 'VERIFIED'};
      }
      return {
        'requestId': 12,
        'clanId': 7,
        'version': 2,
        'status': 'PENDING',
        'hasResult': false
      };
    });
    expect(await repo.restorationUsage(7),
        (limit: 5, consumed: 2, reserved: 1, remaining: 2));
    final upload = await repo.prepareRestoration(
        7, Uint8List.fromList([255, 216, 255, 217]));
    const key = 'restoration-key-1';
    expect(
        (await repo.submitRestoration(7, upload, RestorationMode.colorize, key))
            .id,
        12);
    await repo.submitRestoration(7, upload, RestorationMode.colorize, key);
    expect(requests[2].method, 'PUT');
    expect(requests[2].headers['Authorization'], isNull);
    expect(requests[3].data, {'expectedVersion': 0});
    for (final request in requests.skip(4)) {
      expect(request.headers['Idempotency-Key'], key);
      expect(request.data,
          {'uploadId': 8, 'uploadVersion': 2, 'mode': 'RESTORE_AND_COLORIZE'});
    }
  });

  test('restoration reads scoped status and private result without Bearer',
      () async {
    final requests = <RequestOptions>[];
    final bytes = Uint8List.fromList([255, 216, 255, 217]);
    final repo = await _repo(requests, (request) {
      if (request.path.contains('/storage/')) return bytes;
      if (request.path.endsWith('/result') ||
          request.path.endsWith('/original')) {
        final filename = request.path.split('/').last;
        return {
          'url': 'http://127.0.0.1:18080/storage/$filename',
          'httpMethod': 'GET',
          'expiresAt':
              DateTime.now().add(const Duration(minutes: 5)).toIso8601String(),
        };
      }
      return {
        'requestId': 12,
        'clanId': 7,
        'version': 3,
        'status': 'DONE',
        'hasResult': true,
      };
    });
    expect((await repo.restorationJob(7, 12)).hasResult, isTrue);
    await expectLater(repo.restorationJob(7, 13), throwsA(isA<AppFailure>()));
    expect(await repo.restorationResult(7, 12), bytes);
    expect(requests.last.headers['Authorization'], isNull);
    expect(requests.last.followRedirects, isFalse);
    expect(await repo.restorationOriginal(7, 12), bytes);
    expect(requests[requests.length - 2].path,
        '/clans/7/restoration-requests/12/original');
    expect(requests.last.headers['Authorization'], isNull);
  });

  test('filters restoration history and cancels using the returned version',
      () async {
    final requests = <RequestOptions>[];
    final repo = await _repo(requests, (request) {
      const job = {
        'requestId': 12,
        'clanId': 7,
        'version': 4,
        'status': 'PENDING',
        'hasResult': false
      };
      return request.method == 'GET'
          ? {
              'content': [job],
              'last': true
            }
          : {...job, 'status': 'CANCELLED', 'version': 5};
    });
    final page =
        await repo.restorationJobs(7, 1, filter: RestorationFilter.pending);
    expect(requests.first.queryParameters, containsPair('status', 'PENDING'));
    expect(requests.first.queryParameters, containsPair('page', 1));
    expect((await repo.cancelRestoration(7, page.items.single)).status,
        'CANCELLED');
    expect(requests.last.path, '/clans/7/restoration-requests/12/cancel');
    expect(requests.last.data, {'expectedVersion': 4});
  });

  test('recovers the existing upload with its latest version', () async {
    final requests = <RequestOptions>[];
    final repo = await _repo(
        requests,
        (request) => request.method == 'GET'
            ? {'uploadId': 8, 'version': 2, 'status': 'PENDING'}
            : {'uploadId': 8, 'version': 3, 'status': 'VERIFIED'});
    expect(await repo.recoverRestorationUpload(7, 8), (id: 8, version: 3));
    expect(requests.first.path, '/clans/7/restoration-uploads/8');
    expect(requests.last.path, '/clans/7/restoration-uploads/8/finalize');
    expect(requests.last.data, {'expectedVersion': 2});
  });

  test('creates an album in the active clan with trimmed fields', () async {
    final requests = <RequestOptions>[];
    final repo = await _repo(
        requests,
        (_) => {
              'id': 99,
              'clanId': 7,
              'name': 'Album mới',
              'assetCount': 0,
            });
    final album =
        await repo.createAlbum(7, (name: '  Album mới  ', description: '  '));
    expect(album.id, 99);
    expect(requests.single.path, '/clans/7/media-albums');
    expect(requests.single.method, 'POST');
    expect(requests.single.data,
        {'name': 'Album mới', 'description': null, 'coverUrl': null});
  });

  test('rejects a created album belonging to another clan', () async {
    final repo = await _repo(
        [],
        (_) => {
              'id': 99,
              'clanId': 8,
              'name': 'Album',
              'assetCount': 0,
            });
    await expectLater(
      repo.createAlbum(7, (name: 'Album', description: '')),
      throwsA(isA<AppFailure>().having(
          (error) => error.message, 'message', AppStrings.scopeMismatch)),
    );
  });

  test('shows the backend refusal when the caller cannot create albums',
      () async {
    final requests = <RequestOptions>[];
    final repo = await _repo(requests, (_) => null);
    await expectLater(
      repo.createAlbum(7, (name: 'Album', description: '')),
      throwsA(isA<AppFailure>().having((error) => error.message, 'message',
          AppStrings.albumCreateForbidden)),
    );
    expect(requests, hasLength(1));
  });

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

  test('filters account-wide reports on the backend before paging', () async {
    final requests = <RequestOptions>[];
    final repo = await _repo(requests, (_) => {'content': [], 'last': true});
    final filtered = await repo.reports(1, filter: ReportFilter.reviewing);
    expect(filtered.items, isEmpty);
    expect(requests.single.path, '/reports/me');
    expect(
        requests.single.queryParameters, containsPair('status', 'REVIEWING'));
    expect(requests.single.queryParameters, containsPair('page', 1));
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

  test('member report preflight uses published content after owner read denial',
      () async {
    final requests = <RequestOptions>[];
    final api = await stubApi(
        requests,
        (r) => r.path.endsWith('/content')
            ? const StubReply(200, data: {'title': 'Fixture'})
            : const StubReply(403));
    await RestMemberToolsRepository(api).checkReportTarget(7);
    expect(requests.map((r) => r.path), [
      '/clans/7/website',
      '/clans/7/website/content',
    ]);
  });

  test('website report 404 explains missing or inaccessible target', () async {
    final requests = <RequestOptions>[];
    final api = await stubApi(requests, (_) => const StubReply(404));
    final repo = RestMemberToolsRepository(api);
    await expectLater(
        repo.submit(7, (
          requestId: MemberToolsController.requestId(),
          reason: WebsiteReportReason.privacy,
          description: 'Thông tin cần kiểm tra',
          concernsOwner: false,
        )),
        throwsA(isA<ApiError>().having(
            (e) => e.message, 'message', AppStrings.reportTargetUnavailable)));
    expect(requests.single.path, '/clans/7/reports');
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
        data: data is Uint8List ? data : {'status': 200, 'data': data});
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
