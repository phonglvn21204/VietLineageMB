import 'package:flutter/material.dart';
import '../presentation/subscription/screens/subscription_screen.dart';
import '../api_client/api_error.dart';
import '../presentation/donations/screens/bank_hub_screen.dart';
import '../presentation/donations/screens/bank_transactions_screen.dart';
import '../presentation/donations/screens/donation_notice_screen.dart';
import '../presentation/donations/screens/donation_operations_screen.dart';
import '../presentation/finance/screens/event_finance_screen.dart';
import '../presentation/events/screens/event_media_screen.dart';
import '../presentation/finance/screens/finance_management_screen.dart';
import '../presentation/donations/screens/donation_list_screen.dart';
import '../presentation/donations/screens/donation_configuration_screen.dart';
import '../presentation/donations/screens/donation_ledger_screen.dart';
import '../presentation/donations/screens/campaign_screen.dart';
import '../presentation/donations/screens/donation_detail_screen.dart';
import '../application/member_tools/member_tools_controller.dart';
import '../application/member_tools/request_center_controller.dart';
import '../presentation/feedback/screens/member_reports_screen.dart';
import '../presentation/heritage/screens/member_library_screen.dart';
import '../presentation/heritage/screens/public_library_screen.dart';
import '../presentation/heritage/screens/restoration_access_screen.dart';
import '../application/events/guest_events_controller.dart';
import '../domain/models/guest_event.dart';
import '../presentation/events/screens/guest_events_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../application/account/profile_controller.dart';
import '../application/auth/auth_controller.dart';
import '../application/auth/forgot_password_controller.dart';
import '../application/auth/register_controller.dart';
import '../application/clans/join_clan_controller.dart';
import '../application/genealogy/kinship_controller.dart';
import '../application/genealogy/member_detail_controller.dart';
import '../application/genealogy/member_search_controller.dart';
import '../application/genealogy/tree_graph_controller.dart';
import '../presentation/genealogy/screens/family_tree_graph_screen.dart';
import '../presentation/genealogy/screens/kinship_lookup_screen.dart';
import '../presentation/genealogy/screens/member_detail_screen.dart';
import '../presentation/genealogy/screens/member_search_screen.dart';
import '../presentation/auth/screens/forgot_password_screen.dart';
import '../presentation/auth/screens/register_screen.dart';
import '../presentation/auth/screens/verify_email_screen.dart';
import '../presentation/clans/screens/join_clan_screen.dart';
import '../presentation/profile/screens/change_password_screen.dart';
import '../presentation/profile/screens/edit_profile_screen.dart';
import '../presentation/profile/screens/phone_verify_screen.dart';
import '../application/events/event_detail_controller.dart';
import '../application/events/event_form_controller.dart';
import '../application/events/event_inbox_controller.dart';
import '../presentation/events/screens/event_detail_screen.dart';
import '../presentation/events/screens/location_management_screen.dart';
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
  String? pendingDeepLink;
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: auth,
    redirect: (_, state) async {
      final path = state.matchedLocation;
      if (path.startsWith('/families/')) return null;
      switch (auth.status) {
        case SessionStatus.loading:
        case SessionStatus.restoreFailed:
          if (path == AppRoutes.notifications ||
              path.startsWith(AppRoutes.donationNotices) ||
              path.startsWith('/donation-operations/') ||
              path.startsWith('${AppRoutes.clans}/')) {
            pendingDeepLink = state.uri.toString();
          }
          return path == AppRoutes.splash ? null : AppRoutes.splash;
        case SessionStatus.signedOut:
          pendingDeepLink = null;
          if (path == AppRoutes.login ||
              path == AppRoutes.register ||
              path == AppRoutes.verifyEmail ||
              path == AppRoutes.forgotPassword) {
            return null;
          }
          return AppRoutes.login;
        case SessionStatus.signedIn:
          if (path != AppRoutes.login &&
              path != AppRoutes.splash &&
              path != AppRoutes.register &&
              path != AppRoutes.verifyEmail &&
              path != AppRoutes.forgotPassword) {
            return null;
          }
          final deepLink = pendingDeepLink;
          pendingDeepLink = null;
          if (deepLink != null) return deepLink;
          final account = auth.account;
          if (account == null) return AppRoutes.login;
          final epoch = dependencies.api.sessionEpoch;
          bool current() =>
              auth.account?.id == account.id &&
              auth.status == SessionStatus.signedIn &&
              dependencies.api.sessionEpoch == epoch;
          try {
            final id = await dependencies.clanSelection.read(account.id);
            if (!current()) return null;
            if (id == null) return AppRoutes.clans;
            await dependencies.clans.clan(id);
            if (!current()) return null;
            return AppRoutes.workspace(id);
          } on ApiError catch (error) {
            if (!current()) return null;
            if (error.status == 403 || error.status == 404) {
              try {
                await dependencies.clanSelection.clear(account.id);
              } catch (_) {
                // Storage failure is not an authentication failure.
              }
              return current() ? AppRoutes.clansUnavailable : null;
            }
            return AppRoutes.clansRetry;
          } catch (_) {
            return current() ? AppRoutes.clansRetry : null;
          }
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
          },
          routes: [
            GoRoute(
                path: AppRoutes.guestAlbumsChild,
                builder: (_, state) {
                  final controller = PublicLibraryController(
                    state.pathParameters[AppRoutes.guestSlugParam]!,
                    dependencies.memberTools,
                  );
                  return PublicLibraryScreen(
                      albums: controller.open, openAlbum: controller.album);
                }),
          ]),
      GoRoute(path: AppRoutes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, state) => LoginScreen(
          notice: state.uri.queryParameters[AppRoutes.noticeParam],
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, __) => ChangeNotifierProvider(
          create: (_) => RegisterController(dependencies.authFlow),
          child: const RegisterScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        builder: (_, state) => ChangeNotifierProvider(
          create: (_) => RegisterController(dependencies.authFlow)
            ..seedEmail(state.uri.queryParameters[AppRoutes.emailParam] ?? ''),
          child: VerifyEmailScreen(
            initialEmail: state.uri.queryParameters[AppRoutes.emailParam],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, __) => ChangeNotifierProvider(
          create: (_) => ForgotPasswordController(dependencies.authFlow),
          child: const ForgotPasswordScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (_, __) => ChangeNotifierProvider(
          create: (_) => ProfileController(dependencies.account, auth),
          child: const EditProfileScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.changePassword,
        builder: (_, __) => ChangeNotifierProvider(
          create: (_) => ProfileController(dependencies.account, auth),
          child: const ChangePasswordScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.phoneVerify,
        builder: (_, __) => ChangeNotifierProvider(
          create: (_) => ProfileController(dependencies.account, auth),
          child: const PhoneVerifyScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.donationOperationsRoute,
        redirect: (_, state) => _validId(state, AppRoutes.clanIdParam) &&
                _validId(state, AppRoutes.donationIdParam)
            ? null
            : AppRoutes.clans,
        builder: (_, state) => DonationOperationsScreen(
            key: state.pageKey,
            repository:
                dependencies.donations(_clanId(state), auth.account!.id),
            id: int.parse(state.pathParameters[AppRoutes.donationIdParam]!),
            targetRefundId:
                _positiveQuery(state, AppRoutes.refundRequestIdParam)),
      ),
      GoRoute(
        path: AppRoutes.donationNotices,
        builder: (_, state) => DonationNoticeScreen(
            key: state.pageKey,
            repository: dependencies.donationNotices(),
            loadCampaign: (clanId, id) =>
                dependencies.donations(clanId, auth.account!.id).campaign(id)),
        routes: [
          GoRoute(
            path: AppRoutes.noticeCampaignChild,
            redirect: (_, state) => _validId(state, AppRoutes.clanIdParam) &&
                    _validId(state, AppRoutes.campaignIdParam)
                ? null
                : AppRoutes.donationNotices,
            builder: (_, state) => CampaignScreen(
              key: state.pageKey,
              repository:
                  dependencies.donations(_clanId(state), auth.account!.id),
              id: int.parse(state.pathParameters[AppRoutes.campaignIdParam]!),
            ),
          ),
          GoRoute(
            path: AppRoutes.noticeReceiptChild,
            redirect: (_, state) => _validId(state, AppRoutes.clanIdParam) &&
                    _validId(state, AppRoutes.donationIdParam)
                ? null
                : AppRoutes.donationNotices,
            builder: (_, state) => DonationDetailScreen(
              key: state.pageKey,
              repository:
                  dependencies.donations(_clanId(state), auth.account!.id),
              id: int.parse(state.pathParameters[AppRoutes.donationIdParam]!),
              targetIssueId: _positiveQuery(state, AppRoutes.issueIdParam),
            ),
          ),
        ],
      ),
      GoRoute(
          path: AppRoutes.notifications,
          builder: (_, __) => ChangeNotifierProvider(
              create: (_) => EventInboxController(dependencies.eventFeatures,
                  clans: dependencies.clans)
                ..open(),
              child: const EventInboxScreen())),
      GoRoute(
        path: AppRoutes.clans,
        builder: (_, state) => ChangeNotifierProvider<PagedController<Clan>>(
          create: (_) =>
              PagedController<Clan>(dependencies.clans.clans)..start(),
          child: ClanScreen(
            selectionNotice:
                state.uri.queryParameters[AppRoutes.selectionParam],
            openEvents:
                state.uri.queryParameters[AppRoutes.workspaceTabParam] ==
                    AppRoutes.eventsTab,
          ),
        ),
        routes: [
          GoRoute(
            path: AppRoutes.joinClanChild,
            builder: (_, __) => ChangeNotifierProvider(
              create: (_) => JoinClanController(dependencies.invitations)
                ..loadInvitations(),
              child: const JoinClanScreen(),
            ),
          ),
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
                key: ValueKey((
                  id,
                  state.uri.queryParameters[AppRoutes.workspaceTabParam]
                )),
                create: (_) {
                  final accountId = auth.account!.id;
                  final epoch = dependencies.api.sessionEpoch;
                  return WorkspaceController(id, dependencies.clans,
                      dependencies.trees, dependencies.events,
                      canRestore: () => dependencies.memberTools.canRestore(id),
                      initialTab: state.uri.queryParameters[
                                  AppRoutes.workspaceTabParam] ==
                              AppRoutes.eventsTab
                          ? WorkspaceTab.events
                          : WorkspaceTab.home,
                      onVerified: (clan) async {
                        if (auth.account?.id != accountId ||
                            dependencies.api.sessionEpoch != epoch) {
                          return;
                        }
                        await dependencies.clanSelection
                            .write(accountId, clan.id);
                      })
                    ..open();
                },
                child: WorkspaceScreen(
                    donationNotices: dependencies.donationNotices()),
              );
            },
            routes: [
              GoRoute(
                path: AppRoutes.treeDetailChild,
                redirect: (_, state) => _validId(state, AppRoutes.treeIdParam)
                    ? null
                    : AppRoutes.workspace(_clanId(state)),
                builder: (_, state) {
                  final clanId = _clanId(state);
                  final treeId = _treeId(state);
                  final focus = int.tryParse(
                    state.uri.queryParameters[AppRoutes.focusMemberParam] ?? '',
                  );
                  return ChangeNotifierProvider(
                    key: ValueKey((treeId, focus, state.pageKey)),
                    create: (_) => TreeGraphController(
                      clanId,
                      treeId,
                      dependencies.genealogy,
                      initialFocusMemberId: focus,
                    )..open(),
                    child: FamilyTreeGraphScreen(
                        requests: dependencies.requests(clanId)),
                  );
                },
                routes: [
                  GoRoute(
                    path: AppRoutes.treeSearchChild,
                    builder: (_, state) {
                      final clanId = _clanId(state);
                      final treeId = _treeId(state);
                      return ChangeNotifierProvider(
                        key: ValueKey((treeId, state.pageKey)),
                        create: (_) => MemberSearchController(
                          treeId,
                          dependencies.genealogy,
                        )..search(),
                        child: MemberSearchScreen(
                          clanId: clanId,
                          treeId: treeId,
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: AppRoutes.treeKinshipChild,
                    builder: (_, state) {
                      final treeId = _treeId(state);
                      final fromId = int.tryParse(
                        state.uri.queryParameters[AppRoutes.fromMemberParam] ??
                            '',
                      );
                      return ChangeNotifierProvider(
                        key: ValueKey((treeId, fromId, state.pageKey)),
                        create: (_) => KinshipController(
                          treeId,
                          dependencies.genealogy,
                          initialFromMemberId: fromId,
                        )..open(),
                        child: const KinshipLookupScreen(),
                      );
                    },
                  ),
                  GoRoute(
                    path: AppRoutes.treeMemberDetailChild,
                    redirect: (_, state) =>
                        _validId(state, AppRoutes.memberIdParam)
                            ? null
                            : AppRoutes.familyTree(
                                _clanId(state),
                                _treeId(state),
                              ),
                    builder: (_, state) => ChangeNotifierProvider(
                      key: ValueKey(
                          (_treeId(state), _memberId(state), state.pageKey)),
                      create: (_) => MemberDetailController(
                        _clanId(state),
                        _treeId(state),
                        _memberId(state),
                        dependencies.genealogy,
                      )..open(),
                      child: MemberDetailScreen(
                          requests: dependencies.requests(_clanId(state))),
                    ),
                  ),
                ],
              ),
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
                    path: AppRoutes.fundAccountsChild,
                    builder: (_, state) => DonationConfigurationScreen(
                        key: state.pageKey,
                        repository:
                            dependencies.donationConfiguration(_clanId(state)),
                        events: dependencies.eventFeatures,
                        fundOnly: true),
                  ),
                  GoRoute(
                    path: AppRoutes.campaignCreateChild,
                    builder: (_, state) => DonationConfigurationScreen(
                        key: state.pageKey,
                        repository:
                            dependencies.donationConfiguration(_clanId(state)),
                        events: dependencies.eventFeatures,
                        initialEventId: int.tryParse(state.uri.queryParameters[
                                AppRoutes.donationEventParam] ??
                            '')),
                  ),
                  GoRoute(
                    path: AppRoutes.campaignEditChild,
                    redirect: (_, state) =>
                        _validId(state, AppRoutes.campaignIdParam)
                            ? null
                            : AppRoutes.donations(_clanId(state)),
                    builder: (_, state) => DonationConfigurationScreen(
                        key: state.pageKey,
                        repository:
                            dependencies.donationConfiguration(_clanId(state)),
                        events: dependencies.eventFeatures,
                        campaignId: int.parse(
                            state.pathParameters[AppRoutes.campaignIdParam]!)),
                  ),
                  GoRoute(
                    path: AppRoutes.donationLedgerChild,
                    builder: (_, state) => DonationLedgerScreen(
                      key: state.pageKey,
                      repository: dependencies.donations(
                          _clanId(state), auth.account!.id),
                    ),
                  ),
                  GoRoute(
                    path: AppRoutes.bankTransactionsChild,
                    builder: (_, state) => BankTransactionsScreen(
                        key: state.pageKey,
                        repository: dependencies.donations(
                            _clanId(state), auth.account!.id)),
                  ),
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
                  path: AppRoutes.subscriptionChild,
                  builder: (_, state) => SubscriptionScreen(
                      key: ValueKey((_clanId(state), auth.account!.id)),
                      repository: dependencies.subscription(
                          _clanId(state), auth.account!.id))),
              GoRoute(
                  path: AppRoutes.photoLibraryChild,
                  builder: (_, state) => MemberLibraryScreen(
                      key: state.pageKey,
                      canCreateAlbum: () =>
                          dependencies.eventFeatures.isOwner(_clanId(state)),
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
                          _clanId(state), dependencies.memberTools),
                      center: RequestCenterController(
                          dependencies.requests(_clanId(state)),
                          userId: auth.account!.id))),
              GoRoute(
                  path: AppRoutes.locationsChild,
                  builder: (_, state) => LocationManagementScreen(
                      clanId: _clanId(state),
                      repository: dependencies.eventFeatures)),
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
                        _eventId(state), dependencies.eventFeatures,
                        financeRepository: dependencies.eventFinance(
                            _clanId(state), _eventId(state), auth.account!.id))
                      ..open(),
                    child: EventDetailScreen(
                      financeBuilder: (owner, tab, onTabChanged) {
                        final clanId = _clanId(state);
                        final eventId = _eventId(state);
                        final userId = auth.account!.id;
                        final report =
                            dependencies.eventFinance(clanId, eventId, userId);
                        if (owner) {
                          return FinanceManagementScreen(
                            clanId: clanId,
                            eventId: eventId,
                            events: dependencies.eventFeatures,
                            donations: dependencies.donations(clanId, userId),
                            repository: dependencies.financeManagement(
                                clanId, eventId, userId),
                            reportRepository: report,
                            embeddedTab: tab,
                            onTabChanged: onTabChanged,
                          );
                        }
                        return EventFinanceScreen(
                          repository: report,
                          embeddedTab: tab,
                        );
                      },
                    )),
                routes: [
                  GoRoute(
                      path: AppRoutes.eventMediaChild,
                      builder: (_, state) => EventMediaScreen(
                          key: state.pageKey,
                          clanId: _clanId(state),
                          eventId: _eventId(state),
                          events: dependencies.eventFeatures,
                          repository: dependencies.eventMedia(
                              _clanId(state), _eventId(state)))),
                  GoRoute(
                      path: AppRoutes.eventFinanceManageChild,
                      builder: (_, state) => FinanceManagementScreen(
                          key: state.pageKey,
                          clanId: _clanId(state),
                          eventId: _eventId(state),
                          events: dependencies.eventFeatures,
                          donations: dependencies.donations(
                              _clanId(state), auth.account!.id),
                          repository: dependencies.financeManagement(
                              _clanId(state),
                              _eventId(state),
                              auth.account!.id))),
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
int _treeId(GoRouterState state) =>
    int.parse(state.pathParameters[AppRoutes.treeIdParam]!);
int _memberId(GoRouterState state) =>
    int.parse(state.pathParameters[AppRoutes.memberIdParam]!);

bool _validId(GoRouterState state, String key) =>
    (int.tryParse(state.pathParameters[key] ?? '') ?? 0) > 0;

int? _positiveQuery(GoRouterState state, String key) {
  final value = int.tryParse(state.uri.queryParameters[key] ?? '');
  return value != null && value > 0 ? value : null;
}
