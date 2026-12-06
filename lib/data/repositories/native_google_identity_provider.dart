import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../domain/failure.dart';
import '../../domain/repositories/google_identity_provider.dart';
import '../../shared_ui/constants/app_strings.dart';

class NativeGoogleIdentityProvider implements GoogleIdentityProvider {
  static const _clientId = String.fromEnvironment('GOOGLE_CLIENT_ID');

  @override
  bool get available =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      _clientId.trim().isNotEmpty;

  @override
  Future<String?> requestIdToken() async {
    if (!available) throw const AppFailure(AppStrings.googleLoginNotice);
    final google = GoogleSignIn(serverClientId: _clientId, scopes: ['email']);
    try {
      // Explicit account selection; do not reuse an unrelated Google session.
      await google.signOut();
      final account = await google.signIn();
      if (account == null) return null;
      final token = (await account.authentication).idToken;
      if (token == null || token.isEmpty) {
        throw const AppFailure(AppStrings.googleSignInFailed);
      }
      return token;
    } catch (_) {
      throw const AppFailure(AppStrings.googleSignInFailed);
    } finally {
      try {
        await google.signOut();
      } catch (_) {
        // Backend tokens, not the Google SDK session, authenticate the app.
      }
    }
  }
}
