import 'dart:typed_data';

import '../../api_client/api_client.dart';
import '../../api_client/api_config.dart';
import '../../api_client/api_endpoints.dart';
import '../../api_client/api_error.dart';
import '../../domain/failure.dart';
import '../../domain/models/page_data.dart';
import '../../domain/models/restoration.dart';
import '../../domain/repositories/member_tools_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/json_reader.dart';

class RestMemberToolsRepository implements MemberToolsRepository {
  RestMemberToolsRepository(this.api);

  final ApiClient api;

  Uri? _mediaUrl(String? value) {
    final uri = value == null ? null : Uri.tryParse(value);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        !['https', 'http'].contains(uri.scheme)) {
      return null;
    }
    if (uri.scheme == 'https' || ApiConfig.allowsStorageUpload(uri)) {
      return uri;
    }
    return null;
  }

  @override
  Future<ClanAlbum> createAlbum(int clanId, AlbumInput input) async {
    final name = input.name.trim();
    final description = input.description.trim();
    if (name.isEmpty ||
        name.length > albumNameMaxLength ||
        description.length > albumDescriptionMaxLength) {
      throw const AppFailure(AppStrings.albumInvalidDetails);
    }
    try {
      final data = await api.post(ApiEndpoints.mediaAlbums(clanId), {
        'name': name,
        'description': description.isEmpty ? null : description,
        'coverUrl': null,
      });
      return _album(jsonObject(data), clanId);
    } on ApiError catch (error) {
      if (error.status == 403) {
        throw const AppFailure(AppStrings.albumCreateForbidden);
      }
      if (error.status == 409 && error.code == 'DUPLICATE_ALBUM_NAME') {
        throw const AppFailure(AppStrings.albumDuplicateName);
      }
      rethrow;
    }
  }

  ClanAlbum _album(Map<String, dynamic> json, int clanId) {
    if (positiveId(json, 'clanId') != clanId) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    final count = requiredField<int>(json, 'assetCount');
    if (count < 0) throw const AppFailure(AppStrings.invalidResponse);
    return (
      id: positiveId(json, 'id'),
      name: requiredField<String>(json, 'name'),
      description: optionalText(json, 'description'),
      count: count,
      cover: _mediaUrl(optionalText(json, 'coverViewUrl')) ??
          _mediaUrl(optionalText(json, 'coverUrl')),
    );
  }

  @override
  Future<PageData<ClanAlbum>> albums(
          int clanId, int page, String keyword) async =>
      decodePage(
        await api.get(ApiEndpoints.mediaAlbums(clanId), query: {
          ...pageQuery(page),
          if (keyword.isNotEmpty) 'keyword': keyword,
        }),
        (json) => _album(json, clanId),
      );

  @override
  Future<PageData<ClanMedia>> albumMedia(
      int clanId, int albumId, int page) async {
    final json = jsonObject(await api.get(
      ApiEndpoints.mediaAlbum(clanId, albumId),
      query: pageQuery(page),
    ));
    if (positiveId(json, 'id') != albumId ||
        positiveId(json, 'clanId') != clanId) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return decodePage(json['assets'], (asset) {
      if (asset['albumId'] != null && positiveId(asset, 'albumId') != albumId) {
        throw const AppFailure(AppStrings.scopeMismatch);
      }
      return (
        id: positiveId(asset, 'id'),
        caption: optionalText(asset, 'caption'),
        isImage: requiredField<String>(asset, 'mediaType') == 'IMAGE',
        url: _mediaUrl(optionalText(asset, 'viewUrl')) ??
            _mediaUrl(optionalText(asset, 'fileUrl')),
      );
    });
  }

  @override
  Future<void> uploadPhoto(
      int clanId, int albumId, AlbumPhotoInput photo) async {
    final bytes = photo.bytes;
    final caption = photo.caption.trim();
    final mime = albumPhotoMime(bytes);
    if (mime == null ||
        bytes.length > albumPhotoMaxBytes ||
        caption.length > albumCaptionMaxLength) {
      throw const AppFailure(AppStrings.mediaInvalidPhoto);
    }
    final extension = mime == 'image/jpeg' ? 'jpg' : mime.split('/').last;
    final epoch = api.sessionEpoch;
    final ticket = jsonObject(await api.post(ApiEndpoints.presignedUpload, {
      'targetType': 'MEDIA_ASSET',
      'fileName': 'anh.$extension',
      'contentType': mime,
      'fileSize': bytes.length,
    }));
    final url = Uri.tryParse(requiredField<String>(ticket, 'uploadUrl'));
    final publicUrl = requiredField<String>(ticket, 'publicUrl');
    final expiry =
        DateTime.tryParse(requiredField<String>(ticket, 'expiresAt'));
    if (url == null ||
        _mediaUrl(publicUrl) == null ||
        publicUrl.length > 255 ||
        expiry == null ||
        !expiry.isAfter(DateTime.now()) ||
        ticket['httpMethod'] != 'PUT') {
      throw const AppFailure(AppStrings.mediaStorageUnavailable);
    }
    final signed = ticket['requiredHeaders'];
    final headers = signed == null
        ? <String, String>{}
        : jsonObject(signed).map(
            (key, value) => MapEntry(key.toLowerCase(),
                requiredField<String>(jsonObject(signed), key)),
          );
    if (headers['content-type'] != null && headers['content-type'] != mime) {
      throw const AppFailure(AppStrings.mediaStorageUnavailable);
    }
    headers['content-type'] = mime;
    api.requireSessionEpoch(epoch);
    await api.putSignedPhoto(url, bytes, headers);
    api.requireSessionEpoch(epoch);
    final saved = jsonObject(await api.post(ApiEndpoints.mediaAssets(clanId), {
      'albumId': albumId,
      'fileUrl': publicUrl,
      'mediaType': 'IMAGE',
      'mimeType': mime,
      'fileSize': bytes.length,
      'caption': caption.isEmpty ? null : caption,
    }));
    if (positiveId(saved, 'albumId') != albumId) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
  }

  ReportReceipt _receipt(Map<String, dynamic> json) => (
        id: positiveId(json, 'id'),
        status: requiredField<String>(json, 'status'),
        submittedAt: requiredField<String>(json, 'submittedAt'),
      );

  @override
  Future<PageData<ReportReceipt>> reports(int page,
          {ReportFilter? filter}) async =>
      decodePage(
          await api.get(ApiEndpoints.myReports, query: {
            ...pageQuery(page),
            if (filter != null) 'status': filter.name.toUpperCase(),
          }),
          _receipt);

  @override
  Future<ReportDetail> report(int id) async {
    final json = jsonObject(await api.get(ApiEndpoints.myReport(id)));
    final receipt = _receipt(json);
    if (receipt.id != id) throw const AppFailure(AppStrings.scopeMismatch);
    final content = json['submittedContent'];
    final review = json['review'];
    return (
      receipt: receipt,
      description: content == null
          ? null
          : optionalText(jsonObject(content), 'description'),
      note: review == null ? null : optionalText(jsonObject(review), 'note'),
      outcomeCode: optionalText(json, 'outcomeCode'),
    );
  }

  /// An owner can report their existing draft website; members must be able
  /// to read the published content. Both reads are authorized by the server.
  /// Submission still independently checks scope and eligibility.
  @override
  Future<void> checkReportTarget(int clanId) async {
    try {
      jsonObject(await api.get(ApiEndpoints.clanWebsite(clanId)));
      return;
    } on ApiError catch (error) {
      if (error.status != 403 && error.status != 404) rethrow;
    }
    try {
      jsonObject(await api.get(ApiEndpoints.clanWebsiteContent(clanId)));
    } on ApiError catch (error) {
      if (error.status == 403 || error.status == 404) {
        throw ApiError(AppStrings.reportTargetUnavailable,
            status: error.status, code: error.code);
      }
      rethrow;
    }
  }

  @override
  Future<ReportReceipt> submit(int clanId, WebsiteReport input) async {
    try {
      return _receipt(
          jsonObject(await api.post(ApiEndpoints.clanReports(clanId), {
        'requestId': input.requestId,
        'target': {'type': 'CLAN_WEBSITE'},
        'reasonCode': input.reason.code,
        'description': input.description,
        'concernsOwner': input.concernsOwner,
      })));
    } on ApiError catch (error) {
      if (error.status == 404) {
        throw ApiError(AppStrings.reportTargetUnavailable,
            status: error.status, code: error.code);
      }
      rethrow;
    }
  }

  @override
  Future<bool> canRestore(int clanId) async =>
      await restorationUsage(clanId) != null;

  @override
  Future<PageData<PublicAlbum>> publicAlbums(String slug) async {
    final data = await api.publicGet(ApiEndpoints.publicAlbums(slug));
    if (data is! List) throw const AppFailure(AppStrings.invalidResponse);
    return PageData(List.unmodifiable(data.map((item) {
      final json = jsonObject(item);
      return (
        id: positiveId(json, 'id'),
        name: requiredField<String>(json, 'name'),
        description: optionalText(json, 'description'),
      );
    })), last: true);
  }

  @override
  Future<PageData<ClanMedia>> publicAlbum(String slug, int id, int page) async {
    final json = jsonObject(await api.publicGet(
      ApiEndpoints.publicAlbum(slug, id),
      query: {'page': page},
    ));
    if (positiveId(json, 'id') != id) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return decodePage(
        json['images'],
        (image) => (
              id: positiveId(image, 'id'),
              caption: optionalText(image, 'caption'),
              isImage: true,
              url: _mediaUrl(optionalText(image, 'url')),
            ));
  }

  @override
  Future<RestorationUsage?> restorationUsage(int clanId) async {
    try {
      final data =
          jsonObject(await api.get(ApiEndpoints.restorationUsage(clanId)));
      int count(String field) {
        final value = requiredField<int>(data, field);
        if (value < 0) throw const AppFailure(AppStrings.invalidResponse);
        return value;
      }

      return (
        limit: count('limit'),
        consumed: count('consumed'),
        reserved: count('reserved'),
        remaining: count('remaining')
      );
    } on ApiError catch (error) {
      if (error.status == 403) return null;
      rethrow;
    }
  }

  ({Uri url, Map<String, String> headers}) _signed(
      Object? value, String method) {
    final json = jsonObject(value);
    final uri = Uri.tryParse(requiredField<String>(json, 'url'));
    final expiry = DateTime.tryParse(requiredField<String>(json, 'expiresAt'));
    if (uri == null ||
        expiry == null ||
        !expiry.isAfter(DateTime.now()) ||
        json['httpMethod'] != method) {
      throw const AppFailure(AppStrings.mediaStorageUnavailable);
    }
    final raw = json['requiredHeaders'];
    final headers = raw == null
        ? <String, String>{}
        : jsonObject(raw).map(
            (key, value) => MapEntry(
                key.toLowerCase(), requiredField<String>(jsonObject(raw), key)),
          );
    return (url: uri, headers: headers);
  }

  @override
  Future<RestorationUpload> prepareRestoration(int clanId, Uint8List bytes,
      {void Function(int id)? onTicket}) async {
    final mime = restorationPhotoMime(bytes);
    if (mime == null || bytes.length > restorationMaxBytes) {
      throw const AppFailure(AppStrings.restorationInvalidPhoto);
    }
    final epoch = api.sessionEpoch;
    final ticket =
        jsonObject(await api.post(ApiEndpoints.restorationUploads(clanId), {
      'contentType': mime,
      'fileSize': bytes.length,
    }));
    final id = positiveId(ticket, 'uploadId');
    final version = requiredField<int>(ticket, 'version');
    if (version < 0 || ticket['status'] != 'PENDING') {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    final file = _signed(ticket['file'], 'PUT');
    if (file.headers['content-type'] != null &&
        file.headers['content-type'] != mime) {
      throw const AppFailure(AppStrings.mediaStorageUnavailable);
    }
    file.headers['content-type'] = mime;
    api.requireSessionEpoch(epoch);
    onTicket?.call(id);
    await api.putSignedPhoto(file.url, bytes, file.headers);
    api.requireSessionEpoch(epoch);
    return _finalizeRestoration(clanId, id, version);
  }

  @override
  Future<RestorationUpload> recoverRestorationUpload(int clanId, int id) async {
    final epoch = api.sessionEpoch;
    final current =
        jsonObject(await api.get(ApiEndpoints.restorationUpload(clanId, id)));
    if (positiveId(current, 'uploadId') != id) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    final version = requiredField<int>(current, 'version');
    if (version < 0) throw const AppFailure(AppStrings.invalidResponse);
    api.requireSessionEpoch(epoch);
    return switch (current['status']) {
      'VERIFIED' => (id: id, version: version),
      'PENDING' => await _finalizeRestoration(clanId, id, version),
      'VERIFYING' =>
        throw const AppFailure(AppStrings.restorationUploadVerifying),
      _ => throw const AppFailure(AppStrings.invalidResponse),
    };
  }

  Future<RestorationUpload> _finalizeRestoration(
      int clanId, int id, int version) async {
    final verified = jsonObject(
        await api.post(ApiEndpoints.finalizeRestoration(clanId, id), {
      'expectedVersion': version,
    }));
    if (positiveId(verified, 'uploadId') != id) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    final verifiedVersion = requiredField<int>(verified, 'version');
    if (verified['status'] != 'VERIFIED' || verifiedVersion < version) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    return (id: id, version: verifiedVersion);
  }

  RestorationJob _job(Map<String, dynamic> json, int clanId, {int? id}) {
    final requestId = positiveId(json, 'requestId');
    final version = requiredField<int>(json, 'version');
    if (version < 0) throw const AppFailure(AppStrings.invalidResponse);
    if (positiveId(json, 'clanId') != clanId ||
        (id != null && requestId != id)) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return (
      id: requestId,
      version: version,
      status: requiredField<String>(json, 'status'),
      errorCode: optionalText(json, 'errorCode'),
      hasResult: requiredField<bool>(json, 'hasResult'),
    );
  }

  @override
  Future<RestorationJob> submitRestoration(int clanId, RestorationUpload upload,
          RestorationMode mode, String key) async =>
      _job(
        jsonObject(await api.post(
            ApiEndpoints.restorationRequests(clanId),
            {
              'uploadId': upload.id,
              'uploadVersion': upload.version,
              'mode': switch (mode) {
                RestorationMode.restore => 'RESTORE',
                RestorationMode.colorize => 'RESTORE_AND_COLORIZE',
              },
            },
            idempotencyKey: key)),
        clanId,
      );

  @override
  Future<PageData<RestorationJob>> restorationJobs(int clanId, int page,
          {RestorationFilter? filter}) async =>
      decodePage(
          await api.get(ApiEndpoints.restorationRequests(clanId), query: {
            ...pageQuery(page),
            if (filter != null) 'status': filter.name.toUpperCase(),
          }),
          (json) => _job(json, clanId));

  @override
  Future<RestorationJob> restorationJob(int clanId, int id) async => _job(
      jsonObject(await api.get(ApiEndpoints.restorationRequest(clanId, id))),
      clanId,
      id: id);

  @override
  Future<RestorationJob> cancelRestoration(
          int clanId, RestorationJob job) async =>
      _job(
        jsonObject(await api.post(
            ApiEndpoints.cancelRestoration(clanId, job.id),
            {'expectedVersion': job.version})),
        clanId,
        id: job.id,
      );

  @override
  Future<Uint8List> restorationResult(int clanId, int id) =>
      _downloadRestorationPhoto(ApiEndpoints.restorationResult(clanId, id));

  @override
  Future<Uint8List> restorationOriginal(int clanId, int id) =>
      _downloadRestorationPhoto(ApiEndpoints.restorationOriginal(clanId, id));

  Future<Uint8List> _downloadRestorationPhoto(String path) async {
    final epoch = api.sessionEpoch;
    final file = _signed(await api.get(path), 'GET');
    api.requireSessionEpoch(epoch);
    final bytes = await api.readSignedPhoto(file.url, file.headers);
    api.requireSessionEpoch(epoch);
    return bytes;
  }
}
