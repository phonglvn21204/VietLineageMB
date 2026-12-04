import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../domain/failure.dart';
import '../../domain/models/event_media.dart';
import '../../domain/models/page_data.dart';
import '../../domain/models/private_photo.dart';
import '../../domain/repositories/event_media_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/json_reader.dart';
import '../mappers/private_photo_mapper.dart';

class RestEventMediaRepository implements EventMediaRepository {
  RestEventMediaRepository(this.api, int clanId, int eventId)
      : _base = ApiEndpoints.eventMedia(clanId, eventId),
        _epoch = api.sessionEpoch;
  final ApiClient api;
  final String _base;
  final int _epoch;
  @override
  bool get sessionActive => api.sessionEpoch == _epoch;
  void _require() => api.requireSessionEpoch(_epoch);
  EventMedia _decode(Map<String, dynamic> j) {
    final mime = requiredField<String>(j, 'mimeType');
    final size = requiredField<int>(j, 'fileSize');
    if (j['mediaType'] != 'IMAGE' ||
        !const {'image/jpeg', 'image/png', 'image/webp', 'image/gif'}
            .contains(mime) ||
        size < 1 ||
        size > 20971520) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    return EventMedia(
        positiveId(j, 'id'), mime, size, requiredField<String>(j, 'createdAt'));
  }

  @override
  Future<PageData<EventMedia>> list(int page) async {
    _require();
    final data = await api.get(_base, query: pageQuery(page));
    _require();
    return decodePage(data, _decode);
  }

  @override
  Future<EventMediaTicket> reserve(int version, PrivatePhoto photo) async {
    _require();
    final j = jsonObject(await api.post('$_base/uploads', {
      'expectedVersion': version,
      'contentType': photo.mime,
      'fileSize': photo.bytes.length
    }));
    _require();
    if (j['eventVersion'] != version) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    return EventMediaTicket(
        positiveId(j, 'uploadId'),
        version,
        decodeSignedPrivateFile(jsonObject(j['file']), 'PUT',
            mime: photo.mime));
  }

  @override
  Future<void> upload(EventMediaTicket ticket, PrivatePhoto photo) async {
    _require();
    if (!ticket.file.fresh) {
      throw const AppFailure(AppStrings.mediaStorageUnavailable);
    }
    await api.putSignedPhoto(ticket.file.url, photo.bytes, ticket.file.headers);
    _require();
  }

  @override
  Future<EventMedia> finalize(EventMediaTicket ticket) async {
    _require();
    final j = jsonObject(await api.post('$_base/uploads/${ticket.id}/finalize',
        {'expectedVersion': ticket.version}));
    _require();
    if (requiredField<int>(j, 'eventVersion') < ticket.version) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    return _decode(jsonObject(j['media']));
  }

  @override
  Future<void> detach(int id, int version) async {
    _require();
    await api.delete('$_base/$id', query: {'expectedVersion': version});
    _require();
  }

  @override
  Future<void> attach(int id, int version) async {
    _require();
    final j =
        jsonObject(await api.post('$_base/$id', {'expectedVersion': version}));
    _require();
    if (_decode(jsonObject(j['media'])).id != id ||
        requiredField<int>(j, 'eventVersion') < version) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
  }

  @override
  Future<Uri> download(int id) async {
    _require();
    final j = jsonObject(await api.get('$_base/$id/download'));
    _require();
    return decodeSignedPrivateFile(j, 'GET').url;
  }
}
