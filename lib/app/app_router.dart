import 'package:flutter/material.dart';
import '../presentation/donations/screens/bank_hub_screen.dart';
import '../presentation/finance/screens/event_finance_screen.dart';
import '../presentation/donations/screens/donation_list_screen.dart';
import '../presentation/donations/screens/campaign_screen.dart';
import '../presentation/donations/screens/donation_detail_screen.dart';
import '../application/member_tools/member_tools_controller.dart';
import '../presentation/feedback/screens/member_reports_screen.dart';
import '../presentation/heritage/screens/member_library_screen.dart';
import '../presentation/heritage/screens/restoration_access_screen.dart';
import '../application/events/guest_events_controller.dart';
import '../domain/models/guest_event.dart';
import '../presentation/events/screens/guest_events_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../application/auth/auth_controller.dart';
import '../application/events/event_detail_controller.dart';
import '../application/events/event_form_controller.dart';
import '../application/events/event_inbox_controller.dart';
import '../presentation/events/screens/event_detail_screen.dart';
import '../presentation/events/screens/event_form_screen.dart';
import '../presentation/events/screens/event_inbox_screen.dart';
import '../application/clans/workspace_controller.dart';
import '../application/common/paged_controller.dart';
import '../domain/models/clan.dart';
import '../presentation/auth/screens/login_screen.dart';
import '../presentation/auth/screens/splash_screen.dart';
import '../presentation/clans/screens/clan_screen.dart';
import '../presentation/workspace/screens/workspace_screen.dart';
import '../shared_ui/constants/app_strings.dart';
import 'app_dependencies.dart';
import 'app_routes.dart';

GoRouter createRouter(AppDependencies dependencies) {
  final auth = dependencies.auth;
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: auth,
    redirect: (_, state) {
      final path = state.matchedLocation;
      if (path.startsWith('/families/')) return null;
      switch (auth.status) {
        case SessionStatus.loading:
        case SessionStatus.restoreFailed:
          return path == AppRoutes.splash ? null : AppRoutes.splash;
        case SessionStatus.signedOut:
          return path == AppRoutes.login ? null : AppRoutes.login;
        case SessionStatus.signedIn:
          return path == AppRoutes.login || path == AppRoutes.splash
              ? AppRoutes.clans
              : null;
      }
    },
    routes: [
      GoRoute(
          path: AppRoutes.guestRoute,
          redirect: (_, state) => GuestWebsiteSlug.valid(
                  state.pathParameters[AppRoutes.guestSlugParam] ?? '')
              ? null
              : AppRoutes.login,
          builder: (_, state) {
            final slug = state.pathParameters[AppRoutes.guestSlugParam]!;
            final invitation = state.extra;
            return ChangeNotifierProvider(
                key: ValueKey((slug, state.pageKey)),
                create: (_) {
                  final controller =
                      GuestEventsController(slug, dependencies.guestEvents);
                  final code =
                      invitation is GuestInvitation && invitation.slug == slug
                          ? invitation.code
                          : null;
                  if (code == null) {
                    controller.open();
                  } else {
                    controller.unlock(code);
                  }
                  return controller;
                },
                child: const GuestEventsScreen());
          }),
      GoRoute(path: AppRoutes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, __) => const LoginScreen()),
      GoRoute(
          path: AppRoutes.notifications,
          builder: (_, __) => ChangeNotifierProvider(
              create: (_) =>
                  EventInboxController(dependencies.eventFeatures)..open(),
              child: const EventInboxScreen())),
      GoRoute(
        path: AppRoutes.clans,
        builder: (_, state) => ChangeNotifierProvider<PagedController<Clan>>(
          create: (_) =>
              PagedController<Clan>(dependencies.clans.clans)..start(),
          child: const ClanScreen(),
        ),
        routes: [
          GoRoute(
            path: AppRoutes.clanChild,
            redirect: (_, state) {
              final id = int.tryParse(
                  state.pathParameters[AppRoutes.clanIdParam] ?? '');
              return id == null || id < 1 ? AppRoutes.clans : null;
            },
            builder: (_, state) {
              final id =
                  int.parse(state.pathParameters[AppRoutes.clanIdParam]!);
              return ChangeNotifierProvider(
                key: ValueKey(id),
                create: (_) => WorkspaceController(id, dependencies.clans,
                    dependencies.trees, dependencies.events)
                  ..open(),
                child: const WorkspaceScreen(),
              );
            },
            routes: [
              GoRoute(
                path: AppRoutes.donationListChild,
                builder: (_, state) => DonationListScreen(
                  key: state.pageKey,
                  repository:
                      dependencies.donations(_clanId(state), auth.account!.id),
                  eventId: int.tryParse(
                      state.uri.queryParameters[AppRoutes.donationEventParam] ??
                          ''),
                ),
                routes: [
                  GoRoute(
                    path: AppRoutes.bankHubChild,
                    builder: (_, state) => BankHubScreen(
                      key: state.pageKey,
                      repository: dependencies.bankHub(_clanId(state)),
                    ),
                  ),
                  GoRoute(
                    path: AppRoutes.donationCampaignChild,
                    redirect: (_, state) =>
                        _validId(state, AppRoutes.campaignIdParam)
                            ? null
                            : AppRoutes.donations(_clanId(state)),
                    builder: (_, state) => CampaignScreen(
                      key: state.pageKey,
                      repository: dependencies.donations(
                          _clanId(state), auth.account!.id),
                      id: int.parse(
                          state.pathParameters[AppRoutes.campaignIdParam]!),
                    ),
                  ),
                  GoRoute(
                    path: AppRoutes.donationDetailChild,
                    redirect: (_, state) =>
                        _validId(state, AppRoutes.donationIdParam)
                            ? null
                            : AppRoutes.donations(_clanId(state)),
                    builder: (_, state) => DonationDetailScreen(
                      key: state.pageKey,
                      repository: dependencies.donations(
                          _clanId(state), auth.account!.id),
                      id: int.parse(
                          state.pathParameters[AppRoutes.donationIdParam]!),
                    ),
                  ),
                ],
              ),
              GoRoute(
                  path: AppRoutes.photoLibraryChild,
                  builder: (_, state) => MemberLibraryScreen(
                      tools: MemberToolsController(
                          _clanId(state), dependencies.memberTools))),
              GoRoute(
                  path: AppRoutes.restorationChild,
                  builder: (_, state) => RestorationAccessScreen(
                      tools: MemberToolsController(
                          _clanId(state), dependencies.memberTools))),
              GoRoute(
                  path: AppRoutes.feedbackChild,
                  builder: (_, state) => MemberReportsScreen(
                      tools: MemberToolsController(
                          _clanId(state), dependencies.memberTools))),
              GoRoute(
                  path: AppRoutes.eventCreateChild,
                  builder: (_, state) => ChangeNotifierProvider(
                      create: (_) => EventFormController(
                          _clanId(state), dependencies.eventFeatures)
                        ..open(),
                      child: const EventFormScreen())),
              GoRoute(
                  path: AppRoutes.eventInboxChild,
                  redirect: (_, __) => AppRoutes.notifications),
              GoRoute(
                path: AppRoutes.eventDetailChild,
                redirect: (_, state) {
                  final id = int.tryParse(
                      state.pathParameters[AppRoutes.eventIdParam] ?? '');
                  return id == null || id < 1
                      ? AppRoutes.workspace(_clanId(state))
                      : null;
                },
                builder: (_, state) => ChangeNotifierProvider(
                    key: ValueKey(state.matchedLocation),
                    create: (_) => EventDetailController(_clanId(state),
                        _eventId(state), dependencies.eventFeatures)
                      ..open(),
                    child: const EventDetailScreen()),
                routes: [
                  GoRoute(
                    path: AppRoutes.eventFinanceChild,
                    builder: (_, state) => EventFinanceScreen(
                      key: state.pageKey,
                      repository: dependencies.eventFinance(
                          _clanId(state), _eventId(state), auth.account!.id),
                    ),
                  ),
                  GoRoute(
                      path: AppRoutes.eventEditChild,
                      builder: (_, state) => ChangeNotifierProvider(
                          key: ValueKey(state.matchedLocation),
                          create: (_) => EventFormController(
                              _clanId(state), dependencies.eventFeatures,
                              eventId: _eventId(state))
                            ..open(),
                          child: const EventFormScreen())),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
        body: Center(
            child: FilledButton(
                onPressed: () => context.go(AppRoutes.clans),
                child: const Text(AppStrings.backToClans)))),
  );
}

int _clanId(GoRouterState state) =>
    int.parse(state.pathParameters[AppRoutes.clanIdParam]!);
int _eventId(GoRouterState state) =>
    int.parse(state.pathParameters[AppRoutes.eventIdParam]!);

bool _validId(GoRouterState state, String key) =>
    (int.tryParse(state.pathParameters[key] ?? '') ?? 0) > 0;
