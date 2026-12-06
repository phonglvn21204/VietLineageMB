import 'dart:typed_data';

import '../../api_client/api_client.dart';
import '../../api_client/api_config.dart';
import '../../api_client/api_endpoints.dart';
import '../../api_client/api_error.dart';
import '../../domain/failure.dart';
import '../../domain/models/account.dart';
import '../../domain/repositories/account_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/account_mapper.dart';
import '../mappers/json_reader.dart';

class RestAccountRepository implements AccountRepository {
  RestAccountRepository(this.api);

  static const _maxAvatarBytes = 5 * 1024 * 1024;
  final ApiClient api;

  Uri? _safeMediaUrl(String? value) {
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
  Future<Account> fetchAccount() async =>
      decodeAccount(jsonObject(await api.get(ApiEndpoints.account)));

  @override
  Future<Account> updateProfile({
    String? fullName,
    bool updateAvatar = false,
    String? avatarUrl,
  }) async {
    final body = <String, dynamic>{};
    if (fullName != null) {
      body['fullName'] = fullName.trim();
    }
    if (updateAvatar) {
      if (avatarUrl != null && avatarUrl.trim().length > 255) {
        throw const AppFailure(AppStrings.avatarUrlTooLong);
      }
      body['avatarUrl'] =
          avatarUrl == null || avatarUrl.trim().isEmpty ? null : avatarUrl;
    }
    if (body.isEmpty) {
      throw const AppFailure(AppStrings.badRequest);
    }
    final data = jsonObject(await api.patch(ApiEndpoints.account, body));
    return decodeAccount(data);
  }

  @override
  Future<String> uploadAvatar(Uint8List bytes) async {
    if (bytes.isEmpty || bytes.length > _maxAvatarBytes) {
      throw const AppFailure(AppStrings.avatarInvalidPhoto);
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
      _ => throw const AppFailure(AppStrings.avatarInvalidPhoto),
    };
    final epoch = api.sessionEpoch;
    final ticket = jsonObject(await api.post(ApiEndpoints.presignedUpload, {
      'targetType': 'USER_AVATAR',
      'fileName': 'anh.$extension',
      'contentType': mime,
      'fileSize': bytes.length,
    }));
    final uploadUrl = Uri.tryParse(requiredField<String>(ticket, 'uploadUrl'));
    final publicUrl = requiredField<String>(ticket, 'publicUrl');
    final expiry =
        DateTime.tryParse(requiredField<String>(ticket, 'expiresAt'));
    if (publicUrl.length > 255) {
      throw const AppFailure(AppStrings.avatarUrlTooLong);
    }
    if (expiry != null && !expiry.isAfter(DateTime.now())) {
      throw const AppFailure(AppStrings.storageTicketExpired);
    }
    if (uploadUrl != null && !ApiConfig.allowsStorageUpload(uploadUrl)) {
      throw const AppFailure(AppStrings.storageOriginBlocked);
    }
    if (uploadUrl == null ||
        _safeMediaUrl(publicUrl) == null ||
        expiry == null ||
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
    await api.putSignedPhoto(uploadUrl, bytes, headers);
    api.requireSessionEpoch(epoch);
    return publicUrl;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await api.put(ApiEndpoints.changePassword, {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });
    } on ApiError catch (error) {
      // BE answers a wrong current password with 401 UNAUTHORIZED; an
      // expired token comes from the JWT entry point without that code.
      if (error.status == 401 && error.code == 'UNAUTHORIZED') {
        throw const AppFailure(AppStrings.currentPasswordIncorrect);
      }
      rethrow;
    }
  }

  @override
  Future<void> sendPhoneOtp(String phone) async {
    try {
      await api.post(ApiEndpoints.phoneOtp, {'phone': phone.trim()});
    } on ApiError catch (error) {
      if (error.status == 503) {
        throw const AppFailure(AppStrings.phoneVerificationUnavailable);
      }
      if (error.status == 409) {
        throw const AppFailure(AppStrings.phoneAlreadyUsed);
      }
      if (error.status == 429) {
        throw const AppFailure(AppStrings.rateLimit);
      }
      rethrow;
    }
  }

  @override
  Future<void> verifyPhoneOtp(String code) async {
    try {
      await api.post(ApiEndpoints.phoneVerify, {'code': code.trim()});
    } on ApiError catch (error) {
      if (error.status == 503) {
        throw const AppFailure(AppStrings.phoneVerificationUnavailable);
      }
      if (error.status == 409) {
        throw const AppFailure(AppStrings.phoneAlreadyUsed);
      }
      rethrow;
    }
  }
}
