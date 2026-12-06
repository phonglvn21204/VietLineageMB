abstract interface class GoogleIdentityProvider {
  bool get available;
  Future<String?> requestIdToken();
}

/// The server requires explicit proof of the existing account's password.
class GoogleAccountLinkRequired implements Exception {
  const GoogleAccountLinkRequired();
}
