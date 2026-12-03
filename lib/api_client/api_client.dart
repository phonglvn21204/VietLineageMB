import 'package:dio/dio.dart';
import '../domain/models.dart';
import '../session_store/session_store.dart';
import 'api_config.dart';
import 'api_error.dart';

/// One client per app. Only authenticated GET is automatically replayed.
class ApiClient {
  ApiClient(this.store, {Dio? dio}) : _dio = dio ?? Dio(BaseOptions(
    baseUrl: ApiConfig.baseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 20),
    headers: {'Accept': 'application/json', 'Content-Type': 'application/json'},
  ));
  final Dio _dio;
  final SessionStore store;
  TokenPair? _tokens;
  Future<TokenPair>? _refreshing;
  bool _ending = false;
  void Function()? onExpired;

  Future<bool> loadSession() async {
    _tokens = await store.read();
    return _tokens != null;
  }

  Future<void> setSession(TokenPair tokens) async {
    await store.write(tokens);
    _tokens = tokens;
  }

  Future<void> clearSession() async {
    _tokens = null;
    await store.clear();
  }

  Future<dynamic> publicPost(String path, Map<String, dynamic> body) =>
    _send('POST', path, body: body);

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    final original = _tokens;
    if (original == null || _ending) {
      throw const ApiError('Phiên đăng nhập đã hết hạn.', status: 401);
    }
    try {
      return await _send('GET', path, query: query, token: original.accessToken);
    } on ApiError catch (error) {
      if (error.status != 401 || _ending || _tokens == null) rethrow;
      final tokens = identical(original, _tokens) ? await _refresh() : _tokens!;
      if (_ending || !identical(tokens, _tokens)) {
        throw const ApiError('Phiên đăng nhập đã thay đổi.', status: 401);
      }
      try {
        return await _send('GET', path, query: query, token: tokens.accessToken);
      } on ApiError catch (retryError) {
        if (retryError.status == 401 && identical(tokens, _tokens)) {
          await _expire();
        }
        rethrow;
      }
    }
  }

  Future<TokenPair> _refresh() async {
    final pending = _refreshing;
    if (pending != null) return pending;
    final current = _tokens;
    if (current == null || _ending) {
      throw const ApiError('Phiên đăng nhập đã hết hạn.', status: 401);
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
      final data = await publicPost('/auth/refresh', {'refreshToken': current.refreshToken});
      final next = TokenPair.fromJson(data as Map<String, dynamic>);
      if (!identical(current, _tokens)) {
        throw const ApiError('Phiên đăng nhập đã thay đổi.', status: 401);
      }
      await setSession(next);
      return next;
    } on ApiError catch (error) {
      if ([400, 401, 403].contains(error.status) && identical(current, _tokens)) {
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
    try {
      try {
        await _refreshing;
      } catch (_) {
        // Even if refresh failed, always attempt to clear local credentials.
      }
      final current = _tokens;
      try {
        if (current != null) {
          await publicPost('/auth/logout', {'refreshToken': current.refreshToken});
        }
      } finally {
        await clearSession();
      }
    } finally {
      _ending = false;
    }
  }

  Future<dynamic> _send(String method, String path, {
    Map<String, dynamic>? body, Map<String, dynamic>? query, String? token,
  }) async {
    if (!path.startsWith('/') || path.startsWith('//') || path.contains('://')) {
      throw ArgumentError('Only relative API paths are accepted');
    }
    try {
      final response = await _dio.request<dynamic>(path,
        data: body, queryParameters: query,
        options: Options(method: method, followRedirects: false,
          headers: {if (token != null) 'Authorization': 'Bearer $token'}),
      );
      final envelope = response.data;
      if (envelope is! Map<String, dynamic>) {
        throw const ApiError('Phản hồi máy chủ không hợp lệ.');
      }
      final status = envelope['status'];
      if (status is! int || status < 200 || status >= 300) {
        throw ApiError('Máy chủ từ chối yêu cầu.',
          status: status is int ? status : null, code: envelope['errorCode']?.toString());
      }
      return envelope['data'];
    } on DioException catch (error) {
      throw ApiError.fromDio(error);
    }
  }
}
