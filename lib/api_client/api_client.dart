import 'dart:typed_data';

import 'package:dio/dio.dart';
import '../domain/models.dart';
import '../session_store/session_store.dart';
import 'api_config.dart';
import 'api_error.dart';
import 'api_endpoints.dart';
import '../shared_ui/constants/app_strings.dart';

/// One client per app. Only authenticated GET is automatically replayed.
class ApiClient {
  ApiClient(this.store, {Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: ApiConfig.baseUrl,
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 20),
              headers: {
                'Accept': 'application/json',
                'Content-Type': 'application/json'
              },
            ));
  final Dio _dio;
  final SessionStore store;
  TokenPair? _tokens;
  Future<TokenPair>? _refreshing;
  bool _ending = false;
  int _sessionEpoch = 0;
  void Function()? onExpired;

  Future<void> putSignedPhoto(
      Uri uri, Uint8List bytes, Map<String, String> headers) async {
    const blocked = {
      'authorization',
      'cookie',
      'proxy-authorization',
      'host',
      'origin',
      'referer',
      'set-cookie',
    };
    if (!ApiConfig.allowsStorageUpload(uri) ||
        [...headers.keys, ..._dio.options.headers.keys]
            .any((key) => blocked.contains(key.toLowerCase()))) {
      throw const ApiError(AppStrings.mediaStorageUnavailable);
    }
    try {
      await _dio.putUri<void>(uri,
          data: bytes,
          options: Options(
            headers: headers,
            followRedirects: false,
            sendTimeout: const Duration(seconds: 60),
            receiveTimeout: const Duration(seconds: 30),
            validateStatus: (status) =>
                status != null && status >= 200 && status < 300,
          ));
    } on DioException {
      throw const ApiError(AppStrings.mediaUploadFailed);
    }
  }

  int get sessionEpoch => _sessionEpoch;
  void requireSessionEpoch(int epoch) => _requireCurrent(epoch);

  Future<bool> loadSession() async {
    _sessionEpoch++;
    _tokens = await store.read();
    return _tokens != null;
  }

  Future<void> setSession(TokenPair tokens) async {
    _sessionEpoch++;
    await _writeTokens(tokens);
  }

  Future<void> _writeTokens(TokenPair tokens) async {
    await store.write(tokens);
    _tokens = tokens;
  }

  Future<void> clearSession() async {
    _sessionEpoch++;
    _tokens = null;
    await store.clear();
  }

  Future<dynamic> publicPost(String path, Map<String, dynamic> body) =>
      _send('POST', path, body: body);

  /// Guest reads deliberately send no account Bearer token and never refresh it.
  Future<dynamic> guestEvents(String slug, {String? accessToken}) =>
      _send('GET', ApiEndpoints.guestEvents(slug), websiteToken: accessToken);

  Future<dynamic> exchangeGuestCode(String slug, String code) =>
      _send('POST', ApiEndpoints.guestAccess(slug), body: {'code': code});

  /// Mutations are sent only once; never replay writes after 401 or timeout.
  Future<dynamic> post(String path, Map<String, dynamic> body,
      {String? idempotencyKey}) =>
      _mutate('POST', path, body: body, idempotencyKey: idempotencyKey);

  Future<dynamic> postEmpty(String path) => _mutate('POST', path);

  Future<dynamic> put(String path, Map<String, dynamic> body,
      {String? idempotencyKey}) =>
      _mutate('PUT', path, body: body, idempotencyKey: idempotencyKey);

  Future<dynamic> patch(String path, Map<String, dynamic> body,
      {String? idempotencyKey}) =>
      _mutate('PATCH', path, body: body, idempotencyKey: idempotencyKey);

  Future<dynamic> delete(String path, {Map<String, dynamic>? body}) =>
      _mutate('DELETE', path, body: body);

  Future<dynamic> _mutate(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? idempotencyKey,
  }) async {
    if (idempotencyKey != null &&
        !RegExp(r'^[A-Za-z0-9._:-]{1,128}
    final epoch = _sessionEpoch;
    if (tokens == null || _ending) {
      throw const ApiError(AppStrings.sessionExpired, status: 401);
    }
    final result =
        await _send(method, path, body: body, token: tokens.accessToken,
            idempotencyKey: idempotencyKey);
    _requireCurrent(epoch);
    return result;
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    final original = _tokens;
    final epoch = _sessionEpoch;
    if (original == null || _ending) {
      throw const ApiError(AppStrings.sessionExpired, status: 401);
    }
    try {
      final result =
          await _send('GET', path, query: query, token: original.accessToken);
      _requireCurrent(epoch);
      return result;
    } on ApiError catch (error) {
      if (error.status != 401 ||
          _ending ||
          _tokens == null ||
          epoch != _sessionEpoch) {
        rethrow;
      }
      final tokens = identical(original, _tokens) ? await _refresh() : _tokens!;
      if (_ending || epoch != _sessionEpoch || !identical(tokens, _tokens)) {
        throw const ApiError(AppStrings.sessionChanged, status: 401);
      }
      try {
        final result =
            await _send('GET', path, query: query, token: tokens.accessToken);
        _requireCurrent(epoch);
        return result;
      } on ApiError catch (retryError) {
        if (retryError.status == 401 &&
            epoch == _sessionEpoch &&
            !_ending &&
            identical(tokens, _tokens)) {
          await _expire();
        }
        rethrow;
      }
    }
  }

  void _requireCurrent(int epoch) {
    if (_ending || epoch != _sessionEpoch) {
      throw const ApiError(AppStrings.sessionChanged, status: 401);
    }
  }

  Future<TokenPair> _refresh() async {
    final pending = _refreshing;
    if (pending != null) return pending;
    final current = _tokens;
    if (current == null || _ending) {
      throw const ApiError(AppStrings.sessionExpired, status: 401);
    }
    final task = _rotate(current);
    _refreshing = task;
    try {
      return await task;
    } finally {
      _refreshing = null;
    }
  }

  Future<TokenPair> _rotate(TokenPair current) async {
    try {
      final data = await publicPost(
          ApiEndpoints.refresh, {'refreshToken': current.refreshToken});
      final next = TokenPair.fromJson(data as Map<String, dynamic>);
      if (!identical(current, _tokens)) {
        throw const ApiError(AppStrings.sessionChanged, status: 401);
      }
      await _writeTokens(next);
      return next;
    } on ApiError catch (error) {
      if ([400, 401, 403].contains(error.status) &&
          identical(current, _tokens)) {
        await _expire();
      }
      rethrow;
    }
  }

  Future<void> _expire() async {
    try {
      await clearSession();
    } finally {
      onExpired?.call();
    }
  }

  Future<void> logout() async {
    _ending = true;
    _sessionEpoch++;
    try {
      try {
        await _refreshing;
      } catch (_) {
        // Even if refresh failed, always attempt to clear local credentials.
      }
      final current = _tokens;
      try {
        if (current != null) {
          await publicPost(
              ApiEndpoints.logout, {'refreshToken': current.refreshToken});
        }
      } finally {
        await clearSession();
      }
    } finally {
      _ending = false;
    }
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? query,
    String? token,
    String? websiteToken,
    String? idempotencyKey,
  }) async {
    if (!path.startsWith('/') ||
        path.startsWith('//') ||
        path.contains('://')) {
      throw ArgumentError('Only relative API paths are accepted');
    }
    try {
      final response = await _dio.request<dynamic>(
        path,
        data: body,
        queryParameters: query,
        options: Options(method: method, followRedirects: false, headers: {
          if (token != null) 'Authorization': 'Bearer $token',
          if (idempotencyKey != null) 'Idempotency-Key': idempotencyKey,
          if (websiteToken != null) 'X-Website-Access-Token': websiteToken
        }),
      );
      if (response.statusCode == 204) return null;
      final envelope = response.data;
      if (envelope is! Map<String, dynamic>) {
        throw const ApiError(AppStrings.invalidResponse);
      }
      final status = envelope['status'];
      if (status is! int || status < 200 || status >= 300) {
        throw ApiError(AppStrings.rejected,
            status: status is int ? status : null,
            code: envelope['errorCode']?.toString());
      }
      return envelope['data'];
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }
}
).hasMatch(idempotencyKey)) {
      throw const ApiError(AppStrings.badRequest);
    }
    final tokens = _tokens;
    final epoch = _sessionEpoch;
    if (tokens == null || _ending) {
      throw const ApiError(AppStrings.sessionExpired, status: 401);
    }
    final result =
        await _send(method, path, body: body, token: tokens.accessToken);
    _requireCurrent(epoch);
    return result;
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    final original = _tokens;
    final epoch = _sessionEpoch;
    if (original == null || _ending) {
      throw const ApiError(AppStrings.sessionExpired, status: 401);
    }
    try {
      final result =
          await _send('GET', path, query: query, token: original.accessToken);
      _requireCurrent(epoch);
      return result;
    } on ApiError catch (error) {
      if (error.status != 401 ||
          _ending ||
          _tokens == null ||
          epoch != _sessionEpoch) {
        rethrow;
      }
      final tokens = identical(original, _tokens) ? await _refresh() : _tokens!;
      if (_ending || epoch != _sessionEpoch || !identical(tokens, _tokens)) {
        throw const ApiError(AppStrings.sessionChanged, status: 401);
      }
      try {
        final result =
            await _send('GET', path, query: query, token: tokens.accessToken);
        _requireCurrent(epoch);
        return result;
      } on ApiError catch (retryError) {
        if (retryError.status == 401 &&
            epoch == _sessionEpoch &&
            !_ending &&
            identical(tokens, _tokens)) {
          await _expire();
        }
        rethrow;
      }
    }
  }

  void _requireCurrent(int epoch) {
    if (_ending || epoch != _sessionEpoch) {
      throw const ApiError(AppStrings.sessionChanged, status: 401);
    }
  }

  Future<TokenPair> _refresh() async {
    final pending = _refreshing;
    if (pending != null) return pending;
    final current = _tokens;
    if (current == null || _ending) {
      throw const ApiError(AppStrings.sessionExpired, status: 401);
    }
    final task = _rotate(current);
    _refreshing = task;
    try {
      return await task;
    } finally {
      _refreshing = null;
    }
  }

  Future<TokenPair> _rotate(TokenPair current) async {
    try {
      final data = await publicPost(
          ApiEndpoints.refresh, {'refreshToken': current.refreshToken});
      final next = TokenPair.fromJson(data as Map<String, dynamic>);
      if (!identical(current, _tokens)) {
        throw const ApiError(AppStrings.sessionChanged, status: 401);
      }
      await _writeTokens(next);
      return next;
    } on ApiError catch (error) {
      if ([400, 401, 403].contains(error.status) &&
          identical(current, _tokens)) {
        await _expire();
      }
      rethrow;
    }
  }

  Future<void> _expire() async {
    try {
      await clearSession();
    } finally {
      onExpired?.call();
    }
  }

  Future<void> logout() async {
    _ending = true;
    _sessionEpoch++;
    try {
      try {
        await _refreshing;
      } catch (_) {
        // Even if refresh failed, always attempt to clear local credentials.
      }
      final current = _tokens;
      try {
        if (current != null) {
          await publicPost(
              ApiEndpoints.logout, {'refreshToken': current.refreshToken});
        }
      } finally {
        await clearSession();
      }
    } finally {
      _ending = false;
    }
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? query,
    String? token,
    String? websiteToken,
  }) async {
    if (!path.startsWith('/') ||
        path.startsWith('//') ||
        path.contains('://')) {
      throw ArgumentError('Only relative API paths are accepted');
    }
    try {
      final response = await _dio.request<dynamic>(
        path,
        data: body,
        queryParameters: query,
        options: Options(method: method, followRedirects: false, headers: {
          if (token != null) 'Authorization': 'Bearer $token',
          if (websiteToken != null) 'X-Website-Access-Token': websiteToken
        }),
      );
      if (response.statusCode == 204) return null;
      final envelope = response.data;
      if (envelope is! Map<String, dynamic>) {
        throw const ApiError(AppStrings.invalidResponse);
      }
      final status = envelope['status'];
      if (status is! int || status < 200 || status >= 300) {
        throw ApiError(AppStrings.rejected,
            status: status is int ? status : null,
            code: envelope['errorCode']?.toString());
      }
      return envelope['data'];
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }
}
