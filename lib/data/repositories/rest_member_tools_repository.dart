import '../../api_client/api_client.dart';
import '../../api_client/api_config.dart';
import '../../api_client/api_endpoints.dart';
import '../../api_client/api_error.dart';
import '../../domain/failure.dart';
import '../../domain/models/page_data.dart';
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
    if (uri.scheme == 'https' ||
        uri.origin == Uri.parse(ApiConfig.baseUrl).origin) {
      return uri;
    }
    return null;
  }

  @override
  Future<PageData<ClanAlbum>> albums(
          int clanId, int page, String keyword) async =>
      decodePage(
        await api.get(ApiEndpoints.mediaAlbums(clanId), query: {
          ...pageQuery(page),
          if (keyword.isNotEmpty) 'keyword': keyword,
        }),
        (json) {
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
        },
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
    if (bytes.isEmpty ||
        bytes.length > 20 * 1024 * 1024 ||
        caption.length > 255) {
      throw const AppFailure(AppStrings.mediaInvalidPhoto);
    }
    bool hasAt(int offset, List<int> marker) =>
        bytes.length >= offset + marker.length &&
        List.generate(marker.length, (i) => i)
            .every((i) => bytes[offset + i] == marker[i]);
    final (mime, extension) = switch ((
      hasAt(0, [0xff, 0xd8, 0xff]),
      hasAt(0, [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
      hasAt(0, 'RIFF'.codeUnits) && hasAt(8, 'WEBP'.codeUnits),
    )) {
      (true, _, _) => ('image/jpeg', 'jpg'),
      (_, true, _) => ('image/png', 'png'),
      (_, _, true) => ('image/webp', 'webp'),
      _ => throw const AppFailure(AppStrings.mediaInvalidPhoto),
    };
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
  Future<PageData<ReportReceipt>> reports(int page) async => decodePage(
      await api.get(ApiEndpoints.myReports, query: pageQuery(page)), _receipt);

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
    );
  }

  @override
  Future<ReportReceipt> submit(int clanId, WebsiteReport input) async =>
      _receipt(jsonObject(await api.post(ApiEndpoints.clanReports(clanId), {
        'requestId': input.requestId,
        'target': {'type': 'CLAN_WEBSITE'},
        'reasonCode': input.reason.code,
        'description': input.description,
        'concernsOwner': input.concernsOwner,
      })));

  @override
  Future<bool> canRestore(int clanId) async {
    try {
      await api.get(ApiEndpoints.restorationUsage(clanId));
      return true;
    } on ApiError catch (error) {
      if (error.status == 403) return false;
      rethrow;
    }
  }
}
