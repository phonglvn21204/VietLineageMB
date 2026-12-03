class ApiConfig {
  static const origin = String.fromEnvironment(
    'API_BASE_URL', defaultValue: 'http://127.0.0.1:18080',
  );

  static String get baseUrl {
    final uri = Uri.parse(origin);
    if (!uri.hasAuthority || !['http', 'https'].contains(uri.scheme) ||
        uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/')) {
      throw ArgumentError('API_BASE_URL must be an HTTP(S) origin');
    }
    const release = bool.fromEnvironment('dart.vm.product');
    if (release && uri.scheme != 'https') {
      throw ArgumentError('Release requires an HTTPS API_BASE_URL');
    }
    return '${uri.origin}/api/v1';
  }
}
