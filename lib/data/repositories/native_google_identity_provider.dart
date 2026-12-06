import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../domain/failure.dart';
import '../../domain/repositories/google_identity_provider.dart';
import '../../shared_ui/constants/app_strings.dart';

class NativeGoogleIdentityProvider implements GoogleIdentityProvider {
  /// Public Web OAuth Client ID configured in the VietLineage backend
  /// (`GOOGLE_CLIENT_ID`). Can be overridden per build via
  /// `--dart-define=GOOGLE_CLIENT_ID=...` (not a secret).
  static const _defaultClientId =
      '79344295238-044r7f3tgfhjnhiqplhh4fn6pgir94ar.apps.googleusercontent.com';
  static const _configuredClientId = String.fromEnvironment('GOOGLE_CLIENT_ID');

  static String get _clientId => _configuredClientId.trim().isNotEmpty
      ? _configuredClientId.trim()
      : _defaultClientId;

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
    } on AppFailure {
      rethrow;
    } on PlatformException catch (error) {
      final code = error.code.toLowerCase();
      final message = (error.message ?? '').toLowerCase();
      if (code.contains('cancel') || message.contains('12501')) {
        return null;
      }
      if (code == 'network_error' || message.contains('network')) {
        throw const AppFailure(AppStrings.networkError);
      }
      if (code == 'sign_in_failed' &&
          (message.contains('10:') ||
              message.contains('developer_error') ||
              message.contains('apiexception: 10'))) {
        throw const AppFailure(AppStrings.googleAndroidNotRegistered);
      }
      throw const AppFailure(AppStrings.googleSignInFailed);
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
