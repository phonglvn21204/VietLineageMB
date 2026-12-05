class ApiConfig {
  static const origin = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:18080',
  );

  static bool allowsStorageUpload(Uri uri) {
    const configured = String.fromEnvironment('STORAGE_ALLOWED_ORIGINS');
    final apiOrigin = Uri.parse(baseUrl).origin;
    if (uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        !['http', 'https'].contains(uri.scheme)) {
      return false;
    }
    final allowedOrigin = uri.origin == apiOrigin ||
        configured.split(',').any((entry) => entry.trim() == uri.origin);
    if (uri.scheme == 'http') {
      const release = bool.fromEnvironment('dart.vm.product');
      return !release &&
          allowedOrigin &&
          ['127.0.0.1', 'localhost', '10.0.2.2', '::1'].contains(uri.host);
    }
    return uri.scheme == 'https' && allowedOrigin;
  }

  static String get baseUrl {
    final uri = Uri.parse(origin);
    if (!uri.hasAuthority ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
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
