import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/data/repositories/rest_account_repository.dart';
import 'package:vietlineage_mobile/data/repositories/rest_auth_flow_repository.dart';
import 'package:vietlineage_mobile/data/repositories/rest_invitation_repository.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';
import 'package:vietlineage_mobile/session_store/session_store.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

class _MemoryStore implements SessionStore {
  TokenPair? pair;
  @override
  Future<TokenPair?> read() async => pair;
  @override
  Future<void> write(TokenPair tokens) async => pair = tokens;
  @override
  Future<void> clear() async => pair = null;
}

class _RecordedRequest {
  _RecordedRequest(this.method, this.path, this.data);
  final String method;
  final String path;
  final Object? data;
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);
  final ({int status, Map<String, dynamic> body}) Function(RequestOptions)
      handler;
  final List<_RecordedRequest> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(_RecordedRequest(options.method, options.path, options.data));
    final reply = handler(options);
    return ResponseBody.fromString(
      jsonEncode(reply.body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _envelope(Object? data, {int status = 200}) => {
      'status': status,
      'message': status < 400 ? 'OK' : 'Error',
      'data': data,
    };

void main() {
  test('auth errors explain conflict, OTP and email outage without raw data',
      () async {
    final adapter = _StubAdapter((options) {
      final status = options.path.endsWith('/register')
          ? 409
          : options.path.endsWith('/forgot-password')
              ? 503
              : 400;
      return (status: status, body: _envelope(null, status: status));
    });
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com/api/v1'))
      ..httpClientAdapter = adapter;
    final repo = RestAuthFlowRepository(ApiClient(_MemoryStore(), dio: dio));
    Matcher failure(String message) =>
        throwsA(isA<AppFailure>().having((e) => e.message, 'message', message));
    await expectLater(
        repo.register(
            fullName: 'Test User',
            email: 'test@example.test',
            password: 'TestPass1'),
        failure(AppStrings.registerConflict));
    await expectLater(
        repo.verifyResetOtp(email: 'test@example.test', otp: '123456'),
        failure(AppStrings.emailOtpRejected));
    await expectLater(
        repo.verifyEmail(email: 'test@example.test', otp: '123456'),
        failure(AppStrings.emailOtpRejected));
    await expectLater(repo.forgotPassword(email: 'test@example.test'),
        failure(AppStrings.emailServiceUnavailable));
    await expectLater(
        repo.resetPassword(resetToken: 'invalid', newPassword: 'TestPass2'),
        failure(AppStrings.resetTokenRejected));
  });

  test('auth flow sends exact register, verifyEmail, and 3-step reset payloads',
      () async {
    final store = _MemoryStore();
    final adapter = _StubAdapter((options) {
      if (options.path.endsWith('/auth/register')) {
        return (
          status: 201,
          body: _envelope({
            'id': 7,
            'email': 'duy@example.com',
            'fullName': 'Nguyễn Bảo Duy',
            'emailVerified': false,
            'phoneVerified': false,
          }, status: 201),
        );
      }
      if (options.path.endsWith('/auth/verify-reset-otp')) {
        return (
          status: 200,
          body: _envelope({'resetToken': 'tok-abc', 'expiresIn': 600}),
        );
      }
      if (options.path.endsWith('/auth/google')) {
        return (
          status: 200,
          body: _envelope({
            'accessToken': 'g-access',
            'refreshToken': 'g-refresh',
            'user': {
              'id': 7,
              'email': 'duy@example.com',
              'fullName': 'Nguyễn Bảo Duy',
              'emailVerified': true,
              'phoneVerified': false,
            },
          }),
        );
      }
      return (status: 200, body: _envelope(null));
    });
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com/api/v1'))
      ..httpClientAdapter = adapter;
    final repo = RestAuthFlowRepository(ApiClient(store, dio: dio));

    final registered = await repo.register(
      fullName: ' Nguyễn Bảo Duy ',
      email: ' DUY@Example.com ',
      password: 'Password1',
      phone: '0912345678',
    );
    expect(registered.id, 7);
    expect(adapter.requests.last.data, {
      'fullName': 'Nguyễn Bảo Duy',
      'email': 'duy@example.com',
      'password': 'Password1',
      'phone': '0912345678',
    });

    await repo.verifyEmail(email: 'DUY@Example.com', otp: '123456');
    expect(adapter.requests.last.path, '/auth/verify-email');
    expect(adapter.requests.last.data, {
      'email': 'duy@example.com',
      'otp': '123456',
    });

    await repo.forgotPassword(email: 'DUY@Example.com');
    final reset =
        await repo.verifyResetOtp(email: 'DUY@Example.com', otp: '654321');
    expect(reset.resetToken, 'tok-abc');
    await repo.resetPassword(
        resetToken: reset.resetToken, newPassword: 'NewPassword2');
    expect(adapter.requests.last.data, {
      'resetToken': 'tok-abc',
      'newPassword': 'NewPassword2',
    });

    final googleUser = await repo.loginWithGoogle('google-id-token');
    expect(googleUser.emailVerified, isTrue);
    expect(store.pair?.accessToken, 'g-access');
  });

  test('account repository respects PATCH allowlist and maps 503 phone OTP',
      () async {
    final store = _MemoryStore();
    final adapter = _StubAdapter((options) {
      if (options.path.endsWith('/users/me') && options.method == 'PATCH') {
        return (
          status: 200,
          body: _envelope({
            'id': 7,
            'email': 'duy@example.com',
            'fullName': 'Tên Mới',
            'emailVerified': true,
            'phoneVerified': false,
            'avatarUrl': 'https://cdn.example.com/a.jpg',
          }),
        );
      }
      if (options.path.endsWith('/users/me/phone/otp')) {
        return (status: 503, body: _envelope(null, status: 503));
      }
      return (status: 200, body: _envelope(null));
    });
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com/api/v1'))
      ..httpClientAdapter = adapter;
    final api = ApiClient(store, dio: dio);
    await api.setSession(const TokenPair('acc', 'ref'));
    final repo = RestAccountRepository(api);

    final updated = await repo.updateProfile(fullName: ' Tên Mới ');
    expect(updated.fullName, 'Tên Mới');
    expect(adapter.requests.first.data, {'fullName': 'Tên Mới'});

    await repo.changePassword(
      currentPassword: 'OldPassword1',
      newPassword: 'NewPassword2',
    );
    expect(adapter.requests.last.method, 'PUT');
    expect(adapter.requests.last.path, '/users/me/password');

    await expectLater(
      repo.sendPhoneOtp('0912345678'),
      throwsA(isA<AppFailure>().having(
        (e) => e.message,
        'message',
        AppStrings.phoneVerificationUnavailable,
      )),
    );
  });

  test('invitation repository normalizes invite codes and maps 404, 403, 409',
      () async {
    final store = _MemoryStore();
    final adapter = _StubAdapter((options) {
      if (options.path.endsWith('/invitations/code/ABCD1234')) {
        return (
          status: 200,
          body: _envelope({
            'id': 11,
            'clanId': 5,
            'inviteeEmail': 'duy@example.com',
            'inviteCode': 'ABCD1234',
            'status': 'PENDING',
          }),
        );
      }
      if (options.path.endsWith('/invitations/code/MISSING9')) {
        return (status: 404, body: _envelope(null, status: 404));
      }
      if (options.path.endsWith('/invitations/code/OTHER403')) {
        return (status: 403, body: _envelope(null, status: 403));
      }
      if (options.path.contains('/invitations/code/USED409')) {
        return (status: 409, body: _envelope(null, status: 409));
      }
      return (status: 200, body: _envelope({'content': [], 'last': true}));
    });
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com/api/v1'))
      ..httpClientAdapter = adapter;
    final api = ApiClient(store, dio: dio);
    await api.setSession(const TokenPair('acc', 'ref'));
    final repo = RestInvitationRepository(api);

    final inv = await repo.lookupByCode('  abcd 1234 ');
    expect(inv.clanId, 5);
    expect(inv.isPending, isTrue);

    Matcher failsWith(String message) =>
        throwsA(isA<AppFailure>().having((e) => e.message, 'message', message));

    await expectLater(
      repo.lookupByCode('missing9'),
      failsWith(AppStrings.inviteCodeNotFound),
    );
    await expectLater(
      repo.lookupByCode(' other403 '),
      failsWith(AppStrings.inviteNotForAccount),
    );
    await expectLater(
      repo.lookupByCode('used 409'),
      failsWith(AppStrings.inviteAlreadyHandled),
    );
    await expectLater(
      repo.accept('used409'),
      failsWith(AppStrings.inviteAlreadyHandled),
    );
    await expectLater(
      repo.decline('used409'),
      failsWith(AppStrings.inviteAlreadyHandled),
    );
    expect(
      adapter.requests.skip(1).map((request) => request.path),
      [
        '/invitations/code/MISSING9',
        '/invitations/code/OTHER403',
        '/invitations/code/USED409',
        '/invitations/code/USED409/accept',
        '/invitations/code/USED409/decline',
      ],
    );
  });
}
