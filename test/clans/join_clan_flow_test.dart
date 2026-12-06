import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:vietlineage_mobile/api_client/api_error.dart';
import 'package:vietlineage_mobile/app/app_routes.dart';
import 'package:vietlineage_mobile/application/auth/auth_controller.dart';
import 'package:vietlineage_mobile/application/clans/join_clan_controller.dart';
import 'package:vietlineage_mobile/application/common/paged_controller.dart';
import 'package:vietlineage_mobile/data/repositories/rest_invitation_repository.dart';
import 'package:vietlineage_mobile/domain/models/clan.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/repositories/clan_repository.dart';
import 'package:vietlineage_mobile/domain/repositories/invitation_repository.dart';
import 'package:vietlineage_mobile/presentation/clans/screens/clan_screen.dart';
import 'package:vietlineage_mobile/presentation/clans/screens/join_clan_screen.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_assets.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

import '../auth/register_forgot_screens_test.dart'
    show FakeAuthRepo, FakeInvitationRepo;
import '../support/stub_api.dart';

class _FakeClanRepo implements ClanRepository {
  _FakeClanRepo(this.items);

  final List<Clan> items;
  int listCalls = 0;

  @override
  Future<PageData<Clan>> clans(int page) async {
    listCalls++;
    return PageData(List.of(items), last: true);
  }

  @override
  Future<Clan> clan(int id) async => items.firstWhere((item) => item.id == id);
}

/// Same nesting as the /clans branch of createRouter: the clan list page
/// stays alive below the join screen and below a clan workspace.
GoRouter _clanRouter(ClanRepository clans, FakeInvitationRepo invitations) =>
    GoRouter(
      initialLocation: AppRoutes.clans,
      routes: [
        GoRoute(
          path: AppRoutes.clans,
          builder: (_, __) => ChangeNotifierProvider<PagedController<Clan>>(
            create: (_) => PagedController<Clan>(clans.clans)..start(),
            child: const ClanScreen(),
          ),
          routes: [
            GoRoute(
              path: AppRoutes.joinClanChild,
              builder: (_, __) => ChangeNotifierProvider(
                create: (_) =>
                    JoinClanController(invitations)..loadInvitations(),
                child: const JoinClanScreen(),
              ),
            ),
            GoRoute(
              path: AppRoutes.clanChild,
              // Stands in for WorkspaceScreen and its "Đổi dòng họ" button.
              builder: (context, __) => Scaffold(
                appBar: AppBar(
                  leading: IconButton(
                    tooltip: AppStrings.changeClan,
                    icon: const Icon(AppAssets.backIcon),
                    onPressed: () => context.go(AppRoutes.clans),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );

Future<GoRouter> _pumpClanFlow(
  WidgetTester tester,
  ClanRepository clans,
  FakeInvitationRepo invitations,
) async {
  final auth = AuthController(FakeAuthRepo());
  await auth.restore();
  final router = _clanRouter(clans, invitations);
  addTearDown(router.dispose);
  addTearDown(auth.dispose);
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: auth,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

/// Starts loading the invitation list the way the route does and lets the
/// frames settle. Awaiting a Dio call directly in a widget test never returns
/// under the fake clock, so the test only pumps.
Future<JoinClanController> _pumpJoinScreen(
  WidgetTester tester,
  InvitationRepository invitations,
) async {
  final controller = JoinClanController(invitations)..loadInvitations();
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: controller,
      child: const MaterialApp(home: JoinClanScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}

String _location(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.toString();

final _codeField =
    find.widgetWithText(TextFormField, AppStrings.inviteCodeLabel);
final _lookupButton =
    find.widgetWithText(FilledButton, AppStrings.lookupInvite);

void main() {
  const oldClan = Clan(id: 1, name: 'Họ Trần Hà Tĩnh');

  testWidgets('accepting an invite opens that clan and the list reloads',
      (tester) async {
    final clans = _FakeClanRepo([oldClan]);
    final invitations = FakeInvitationRepo();
    final router = await _pumpClanFlow(tester, clans, invitations);
    expect(find.text(oldClan.name), findsOneWidget);
    expect(clans.listCalls, 1);

    await tester.tap(find.text(AppStrings.joinClan));
    await tester.pumpAndSettle();
    final acceptButton =
        find.widgetWithText(FilledButton, AppStrings.acceptInvite);
    await tester.ensureVisible(acceptButton);
    await tester.tap(acceptButton);
    await tester.pumpAndSettle();

    const invite = FakeInvitationRepo.pendingInvite;
    expect(invitations.accepted, [invite.inviteCode]);
    expect(_location(router), AppRoutes.workspace(invite.clanId));

    // From now on the server lists the clan that was just joined.
    clans.items.add(const Clan(id: 3, name: 'Họ Nguyễn Nghệ An'));
    await tester.tap(find.byTooltip(AppStrings.changeClan));
    await tester.pumpAndSettle();

    expect(_location(router), AppRoutes.clans);
    expect(clans.listCalls, 2);
    expect(find.text('Họ Nguyễn Nghệ An'), findsOneWidget);
    expect(find.text(oldClan.name), findsOneWidget);
  });

  testWidgets('declining an invite confirms first, then removes it',
      (tester) async {
    final invitations = FakeInvitationRepo();
    await _pumpClanFlow(tester, _FakeClanRepo([oldClan]), invitations);
    await tester.tap(find.text(AppStrings.joinClan));
    await tester.pumpAndSettle();
    const code = 'INVITE123456';
    final declineButton =
        find.widgetWithText(OutlinedButton, AppStrings.declineInvite);
    await tester.ensureVisible(declineButton);
    expect(find.text(AppStrings.inviteCodeDisplay(code)), findsOneWidget);

    await tester.tap(declineButton);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.declineInviteConfirmTitle), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, AppStrings.cancel));
    await tester.pumpAndSettle();
    expect(invitations.declined, isEmpty);
    expect(find.text(AppStrings.inviteCodeDisplay(code)), findsOneWidget);

    await tester.tap(declineButton);
    await tester.pumpAndSettle();
    await tester
        .tap(find.widgetWithText(FilledButton, AppStrings.declineInvite));
    await tester.pumpAndSettle();

    expect(invitations.declined, [code]);
    expect(invitations.accepted, isEmpty);
    expect(find.byType(JoinClanScreen), findsOneWidget);
    expect(find.text(AppStrings.inviteCodeDisplay(code)), findsNothing);
    expect(find.text(AppStrings.noPendingInvitations), findsOneWidget);
    expect(find.text(AppStrings.inviteDeclined), findsWidgets);
  });

  testWidgets('join clan supports Done key lookup and pull-to-refresh',
      (tester) async {
    final invitations = FakeInvitationRepo();
    await _pumpJoinScreen(tester, invitations);

    expect(find.byType(RefreshIndicator), findsOneWidget);
    await tester.enterText(_codeField, 'done1234');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.inviteCodeDisplay('DONE1234')), findsOneWidget);
  });

  testWidgets('invite lookup explains 404, 403 and 409 in plain words',
      timeout: const Timeout(Duration(minutes: 1)), (tester) async {
    final requests = <RequestOptions>[];
    final api = await stubApi(requests, (request) {
      final status = switch (request.path) {
        '/invitations/code/MISSING404' => 404,
        '/invitations/code/OTHER403' => 403,
        '/invitations/code/USED409' => 409,
        _ => 200,
      };
      return StubReply(
        status,
        data: status == 200 ? {'content': [], 'last': true} : null,
      );
    });
    final controller =
        await _pumpJoinScreen(tester, RestInvitationRepository(api));

    for (final (typed, message) in [
      ('missing 404', AppStrings.inviteCodeNotFound),
      ('other403', AppStrings.inviteNotForAccount),
      ('Used409', AppStrings.inviteAlreadyHandled),
    ]) {
      await tester.enterText(_codeField, typed);
      await tester.ensureVisible(_lookupButton);
      await tester.tap(_lookupButton);
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget, reason: typed);
      expect(controller.found, isNull);
      expect(
        find.widgetWithText(FilledButton, AppStrings.acceptInvite),
        findsNothing,
      );
    }
    expect(
      requests.skip(1).map((request) => request.path),
      [
        '/invitations/code/MISSING404',
        '/invitations/code/OTHER403',
        '/invitations/code/USED409',
      ],
    );
    expect(controller.listError, isNull);
  });

  testWidgets('a failing invitation list keeps the invite code box usable',
      (tester) async {
    // Docker BE 44effb8 has no GET /invitations/me and answers 500.
    final invitations = FakeInvitationRepo()
      ..listError = const ApiError(AppStrings.serverError, status: 500);
    final controller = await _pumpJoinScreen(tester, invitations);

    expect(controller.listError, AppStrings.serverError);
    expect(controller.actionError, isNull);
    expect(find.text(AppStrings.serverError), findsOneWidget);
    expect(tester.widget<TextFormField>(_codeField).enabled, isTrue);

    await tester.enterText(_codeField, 'abcd1234');
    await tester.ensureVisible(_lookupButton);
    await tester.tap(_lookupButton);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.inviteCodeDisplay('ABCD1234')), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, AppStrings.acceptInvite),
      findsOneWidget,
    );
    expect(controller.actionError, isNull);
    expect(controller.listError, AppStrings.serverError);

    invitations.listError = null;
    await tester.scrollUntilVisible(
      find.text(AppStrings.retry),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.retry));
    await tester.pumpAndSettle();
    expect(controller.listError, isNull);
    expect(
      find.text(AppStrings.inviteCodeDisplay('INVITE123456')),
      findsOneWidget,
    );
  });
}
