class ApiConfig {
  static const origin = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:18080',
  );

  static final _cloudflareR2Host = RegExp(
    r'^(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)?[a-f0-9]{32}\.r2\.cloudflarestorage\.com$',
  );

  static bool _isDefaultHttpsStorage(Uri uri, Uri apiUri) {
    if (uri.scheme != 'https' || (uri.hasPort && uri.port != 443)) {
      return false;
    }
    final host = uri.host.toLowerCase();
    if (_cloudflareR2Host.hasMatch(host)) {
      return true;
    }
    final apiHost = apiUri.host.toLowerCase();
    const deployedApex = 'giaphaviet.site';
    if ((apiHost == deployedApex || apiHost.endsWith('.$deployedApex')) &&
        (host == deployedApex || host.endsWith('.$deployedApex'))) {
      return true;
    }
    return false;
  }

  static bool allowsStorageUpload(Uri uri) {
    const configured = String.fromEnvironment('STORAGE_ALLOWED_ORIGINS');
    final apiUri = Uri.parse(baseUrl);
    final apiOrigin = apiUri.origin;
    if (uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        !['http', 'https'].contains(uri.scheme)) {
      return false;
    }
    final configuredOrigins = configured
        .split(',')
        .map((entry) => entry.trim())
        .where((entry) => entry.isNotEmpty)
        .toList(growable: false);
    const loopbackHosts = ['127.0.0.1', 'localhost', '10.0.2.2', '::1'];
    final allowedOrigin = uri.origin == apiOrigin ||
        (configuredOrigins.isNotEmpty
            ? configuredOrigins.contains(uri.origin)
            : (_isDefaultHttpsStorage(uri, apiUri) ||
                (uri.scheme == 'http' &&
                    loopbackHosts.contains(uri.host) &&
                    uri.port == 19000)));
    if (uri.scheme == 'http') {
      const release = bool.fromEnvironment('dart.vm.product');
      return !release && allowedOrigin && loopbackHosts.contains(uri.host);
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
