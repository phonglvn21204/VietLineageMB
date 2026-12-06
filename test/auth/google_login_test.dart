import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/auth/auth_controller.dart';
import 'package:vietlineage_mobile/data/repositories/rest_auth_flow_repository.dart';
import 'package:vietlineage_mobile/domain/repositories/google_identity_provider.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

import '../auth_controller_test.dart' show FakeAuth;
import '../support/stub_api.dart';

class _Identity implements GoogleIdentityProvider {
  _Identity(this.token);
  final String? token;
  @override
  bool get available => true;
  @override
  Future<String?> requestIdToken() async => token;
}

const _session = {
  'accessToken': 'test-access',
  'refreshToken': 'test-refresh',
  'user': {
    'id': 5,
    'email': 'fixture@example.test',
    'fullName': 'Fixture',
    'emailVerified': true,
    'phoneVerified': false,
  },
};

void main() {
  test('Google login uses backend session, cancellation does not send token',
      () async {
    final requests = <RequestOptions>[];
    final api =
        await stubApi(requests, (_) => const StubReply(200, data: _session));
    final flow = RestAuthFlowRepository(api);
    final cancelled = AuthController(FakeAuth(),
        googleProvider: _Identity(null), authFlow: flow);
    addTearDown(cancelled.dispose);
    await cancelled.restore();
    await cancelled.loginGoogle();
    expect(cancelled.status, SessionStatus.signedOut);
    expect(requests, isEmpty);

    final controller = AuthController(FakeAuth(),
        googleProvider: _Identity('fixture-id-token'), authFlow: flow);
    addTearDown(controller.dispose);
    await controller.restore();
    await controller.loginGoogle();
    expect(requests.single.path, '/auth/google');
    expect(requests.single.data, {'idToken': 'fixture-id-token'});
    expect(controller.status, SessionStatus.signedIn);
    expect(controller.account?.id, 5);
  });

  test('existing Google email requires explicit password and never auto-links',
      () async {
    final requests = <RequestOptions>[];
    final api = await stubApi(requests, (r) {
      if (r.path == '/auth/google') {
        return const StubReply(409, errorCode: 'GOOGLE_ACCOUNT_LINK_REQUIRED');
      }
      return const StubReply(200, data: _session);
    });
    final controller = AuthController(FakeAuth(),
        googleProvider: _Identity('fixture-id-token'),
        authFlow: RestAuthFlowRepository(api));
    addTearDown(controller.dispose);
    await controller.restore();
    await controller.loginGoogle();
    expect(controller.status, SessionStatus.signedOut);
    expect(controller.googleLinkPending, isTrue);
    expect(controller.error, AppStrings.googleLinkRequired);
    expect(requests, hasLength(1));
    await controller.linkGoogle('fixture-password');
    expect(requests.last.path, '/auth/google/link');
    expect(requests.last.data, {
      'idToken': 'fixture-id-token',
      'currentPassword': 'fixture-password',
    });
    expect(controller.status, SessionStatus.signedIn);
    expect(controller.googleLinkPending, isFalse);
  });

  test('cancelled link cannot submit old token', () async {
    final requests = <RequestOptions>[];
    final api = await stubApi(requests,
        (_) => const StubReply(409, errorCode: 'GOOGLE_ACCOUNT_LINK_REQUIRED'));
    final controller = AuthController(FakeAuth(),
        googleProvider: _Identity('fixture-id-token'),
        authFlow: RestAuthFlowRepository(api));
    addTearDown(controller.dispose);
    await controller.restore();
    await controller.loginGoogle();
    controller.cancelGoogleLink();
    await controller.linkGoogle('fixture-password');
    expect(requests, hasLength(1));
    expect(controller.googleLinkPending, isFalse);
    expect(controller.status, SessionStatus.signedOut);
  });
}
