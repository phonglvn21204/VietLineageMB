import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/api_client/api_error.dart';
import 'package:vietlineage_mobile/app/app_error_handler.dart';
import 'package:vietlineage_mobile/application/auth/register_controller.dart';
import 'package:vietlineage_mobile/application/events/event_detail_controller.dart';
import 'package:vietlineage_mobile/application/events/location_management_controller.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/account.dart';
import 'package:vietlineage_mobile/domain/models/clan_event.dart';
import 'package:vietlineage_mobile/domain/models/event_detail.dart';
import 'package:vietlineage_mobile/domain/models/event_options.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/models/token_pair.dart';
import 'package:vietlineage_mobile/domain/repositories/auth_flow_repository.dart';
import 'package:vietlineage_mobile/domain/repositories/event_feature_repository.dart';
import 'package:vietlineage_mobile/presentation/auth/screens/register_screen.dart';
import 'package:vietlineage_mobile/presentation/events/screens/event_detail_screen.dart';
import 'package:vietlineage_mobile/presentation/events/screens/location_management_screen.dart';
import 'package:vietlineage_mobile/session_store/session_store.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

class _MemoryStore implements SessionStore {
  TokenPair? pair;
  @override
  Future<TokenPair?> read() async => pair;
  @override
  Future<void> write(TokenPair tokens) async {
    pair = tokens;
  }

  @override
  Future<void> clear() async {
    pair = null;
  }
}

class _EnvelopeAdapter implements HttpClientAdapter {
  _EnvelopeAdapter(this.payload);
  final Map<String, dynamic> payload;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      ResponseBody.fromString(
        jsonEncode(payload),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json; charset=utf-8'],
        },
      );

  @override
  void close({bool force = false}) {}
}

class _ConflictAuthFlowRepo implements AuthFlowRepository {
  @override
  Future<Account> register({
    required String fullName,
    required String email,
    required String password,
    String? phone,
  }) async =>
      throw const AppFailure(AppStrings.registerConflict);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Unexpected call: ${invocation.memberName}');
}

class _NonOwnerEventRepo implements EventFeatureRepository {
  _NonOwnerEventRepo({this.ownerAllowed = false});
  bool ownerAllowed;

  @override
  Future<bool> isOwner(int clanId) async => ownerAllowed;

  @override
  Future<EventDetail> detail(int clanId, int eventId) async => EventDetail(
        summary: ClanEvent(
          id: eventId,
          clanId: clanId,
          name: 'Sự kiện nháp riêng tư',
          status: 'DRAFT',
          startTime: '2026-12-20T09:00:00',
        ),
        type: 'MEETING',
        version: 1,
      );

  @override
  Future<PageData<EventPlace>> places(int clanId, int page) async =>
      const PageData<EventPlace>(<EventPlace>[], last: true);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Unexpected call: ${invocation.memberName}');
}

void main() {
  test('P1-20: user-facing strings do not leak API, Backend, IN_APP, or token',
      () {
    const audited = [
      AppStrings.networkError,
      AppStrings.reminderNote,
      AppStrings.goongConsent,
      AppStrings.bankDisabled,
      AppStrings.bankExternalConfirm,
      AppStrings.refundNotTransfer,
      AppStrings.donationPendingNotice,
      AppStrings.feedbackProposalHistoricalHelp,
    ];
    final technical =
        RegExp(r'\b(API|Backend|IN_APP|token)\b', caseSensitive: false);
    for (final text in audited) {
      expect(technical.hasMatch(text), isFalse,
          reason: 'Technical copy: $text');
    }
  });

  test('P1-19: duplicate registration message explicitly mentions email', () {
    expect(AppStrings.registerConflict.toLowerCase(), contains('email'));
    expect(AppStrings.registerConflict, contains('Email này đã'));
  });

  test('P1-21: non-2xx 403 envelope maps to AppStrings.forbidden', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid/api/v1'))
      ..httpClientAdapter = _EnvelopeAdapter({
        'status': 403,
        'errorCode': 'ACCESS_DENIED',
        'message': 'Forbidden',
      });
    final api = ApiClient(_MemoryStore(), dio: dio);
    await api.setSession(const TokenPair('a1', 'r1'));
    await expectLater(
      api.get('/clans/1/events'),
      throwsA(isA<ApiError>()
          .having((e) => e.status, 'status', 403)
          .having((e) => e.message, 'message', AppStrings.forbidden)),
    );
    dio.close();
  });

  testWidgets(
      'P1-21: LocationManagementScreen shows forbidden when non-owner opens it',
      (tester) async {
    final repo = _NonOwnerEventRepo(ownerAllowed: false);
    await tester.pumpWidget(MaterialApp(
      home: LocationManagementScreen(clanId: 7, repository: repo),
    ));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.forbidden), findsOneWidget);
    expect(find.text(AppStrings.permissionUnknown), findsNothing);
  });

  test(
      'P1-21: LocationManagementController reports forbidden when ownership is lost before write',
      () async {
    final repo = _NonOwnerEventRepo(ownerAllowed: true);
    final controller = LocationManagementController(7, repo);
    await controller.open();
    expect(controller.owner, isTrue);

    repo.ownerAllowed = false;
    await controller.save(const PlaceDraft(
      name: 'Từ đường',
      type: 'ANCESTRAL_HALL',
      visibility: 'MEMBERS_ONLY',
    ));
    expect(controller.error, AppStrings.forbidden);
    controller.dispose();
  });

  testWidgets(
      'P1-21: EventDetailScreen shows forbidden when non-owner opens a draft event',
      (tester) async {
    final repo = _NonOwnerEventRepo(ownerAllowed: false);
    final controller = EventDetailController(7, 42, repo);
    await controller.open();
    await tester.pumpWidget(MaterialApp(
      home: ChangeNotifierProvider<EventDetailController>.value(
        value: controller,
        child: const EventDetailScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.forbidden), findsOneWidget);
    expect(find.text(AppStrings.permissionUnknown), findsNothing);
    controller.dispose();
  });

  testWidgets(
      'P1-19: RegisterScreen displays email-specific conflict and recovery actions',
      (tester) async {
    final controller = RegisterController(_ConflictAuthFlowRepo());
    await controller.register(
      fullName: 'Nguyễn Văn A',
      email: 'used@example.test',
      password: 'Password123!',
    );
    await tester.pumpWidget(MaterialApp(
      home: ChangeNotifierProvider<RegisterController>.value(
        value: controller,
        child: const RegisterScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.registerConflict), findsOneWidget);
    expect(find.text(AppStrings.verifyEmailTitle), findsOneWidget);
    expect(find.text(AppStrings.forgotPassword), findsOneWidget);
    controller.dispose();
  });

  testWidgets(
      'P1-21: global error widget renders safe Vietnamese copy without raw details',
      (tester) async {
    final previousErrorWidget = ErrorWidget.builder;
    final previousFlutterError = FlutterError.onError;
    final previousPlatformError =
        WidgetsBinding.instance.platformDispatcher.onError;
    addTearDown(() {
      ErrorWidget.builder = previousErrorWidget;
      FlutterError.onError = previousFlutterError;
      WidgetsBinding.instance.platformDispatcher.onError =
          previousPlatformError;
    });

    installGlobalErrorHandlers();
    expect(ErrorWidget.builder, same(buildSafeErrorWidget));

    final widget = ErrorWidget.builder(FlutterErrorDetails(
      exception: StateError('Bearer secret-token-leak'),
    ));
    await tester.pumpWidget(widget);
    expect(find.text(AppStrings.unexpectedScreenError), findsOneWidget);
    expect(find.textContaining('secret-token-leak'), findsNothing);
    expect(find.textContaining('StateError'), findsNothing);
  });

  testWidgets('P1-21: the fallback card stays inside a small broken area',
      (tester) async {
    for (final size in const [Size(48, 48), Size(160, 120), Size(320, 72)]) {
      await tester.pumpWidget(Center(
        child: SizedBox.fromSize(
          size: size,
          child: buildSafeErrorWidget(
              const FlutterErrorDetails(exception: 'broken')),
        ),
      ));
      expect(tester.takeException(), isNull, reason: '$size');
      final area = tester.getRect(find.byType(ColoredBox));
      final text = tester.getRect(find.text(AppStrings.unexpectedScreenError));
      expect(area.expandToInclude(text), area, reason: '$size');
    }
  });
}
