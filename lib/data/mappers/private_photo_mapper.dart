import '../../api_client/api_config.dart';
import '../../domain/failure.dart';
import '../../domain/models/private_photo.dart';
import '../../shared_ui/constants/app_strings.dart';
import 'json_reader.dart';

SignedPrivateFile decodeSignedPrivateFile(Map<String, dynamic> j, String method,
    {String? mime}) {
  final uri = Uri.tryParse(requiredField<String>(j, 'url'));
  final text = requiredField<String>(j, 'expiresAt');
  final expires = DateTime.tryParse(text);
  if (uri == null ||
      !ApiConfig.allowsStorageUpload(uri) ||
      expires == null ||
      !RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(text) ||
      !expires.isAfter(DateTime.now()) ||
      j['httpMethod'] != method) {
    throw const AppFailure(AppStrings.mediaStorageUnavailable);
  }
  final headers = <String, String>{};
  final raw = j['requiredHeaders'] == null
      ? <String, dynamic>{}
      : jsonObject(j['requiredHeaders']);
  for (final entry in raw.entries) {
    final key = entry.key.toLowerCase();
    if (headers.containsKey(key) ||
        entry.value is! String ||
        const {
          'authorization',
          'cookie',
          'proxy-authorization',
          'host',
          'origin',
          'referer',
          'set-cookie'
        }.contains(key)) {
      throw const AppFailure(AppStrings.mediaStorageUnavailable);
    }
    headers[key] = entry.value as String;
  }
  if (method == 'GET' && headers.isNotEmpty) {
    throw const AppFailure(AppStrings.mediaStorageUnavailable);
  }
  if (mime != null) {
    if (headers['content-type'] != null && headers['content-type'] != mime) {
      throw const AppFailure(AppStrings.mediaStorageUnavailable);
    }
    headers['content-type'] = mime;
  }
  return SignedPrivateFile(
      url: uri,
      method: method,
      expiresAt: expires,
      headers: Map.unmodifiable(headers));
}
