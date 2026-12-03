import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../application/auth/auth_controller.dart';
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
      switch (auth.status) {
        case SessionStatus.loading:
        case SessionStatus.restoreFailed:
          return path == AppRoutes.splash ? null : AppRoutes.splash;
        case SessionStatus.signedOut:
          return path == AppRoutes.login ? null : AppRoutes.login;
        case SessionStatus.signedIn:
          return path == AppRoutes.login || path == AppRoutes.splash ? AppRoutes.clans : null;
      }
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, __) => const LoginScreen()),
      GoRoute(path: AppRoutes.clans, builder: (_, state) =>
        ChangeNotifierProvider<PagedController<Clan>>(
          create: (_) => PagedController<Clan>(dependencies.clans.clans)..start(),
          child: const ClanScreen(),
        ),
        routes: [
          GoRoute(path: AppRoutes.clanChild,
            redirect: (_, state) {
              final id = int.tryParse(state.pathParameters[AppRoutes.clanIdParam] ?? '');
              return id == null || id < 1 ? AppRoutes.clans : null;
            },
            builder: (_, state) {
              final id = int.parse(state.pathParameters[AppRoutes.clanIdParam]!);
              return ChangeNotifierProvider(
                key: ValueKey(id),
                create: (_) => WorkspaceController(
                  id, dependencies.clans, dependencies.trees, dependencies.events)..open(),
                child: const WorkspaceScreen(),
              );
            },
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(body: Center(child: FilledButton(
      onPressed: () => context.go(AppRoutes.clans), child: const Text(AppStrings.backToClans)))),
  );
}
