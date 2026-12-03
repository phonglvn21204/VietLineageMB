import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../api_client/api_client.dart';
import '../application/auth_controller.dart';
import '../data/rest_repositories.dart';
import '../domain/repositories.dart';
import '../presentation/auth/login_screen.dart';
import '../presentation/clans/clan_screen.dart';
import '../presentation/workspace/workspace_screen.dart';
import '../session_store/session_store.dart';
import '../shared_ui/theme.dart';

class VietLineageApp extends StatefulWidget {
  const VietLineageApp({super.key});
  @override
  State<VietLineageApp> createState() => _VietLineageAppState();
}

class _VietLineageAppState extends State<VietLineageApp> {
  late final ApiClient api;
  late final AuthController auth;
  late final WorkspaceRepository workspace;
  late final GoRouter router;

  @override
  void initState() {
    super.initState();
    api = ApiClient(SecureSessionStore());
    auth = AuthController(RestAuthRepository(api));
    api.onExpired = auth.expired;
    workspace = RestWorkspaceRepository(api);
    router = GoRouter(
      initialLocation: '/splash',
      refreshListenable: auth,
      redirect: (_, state) {
        final path = state.matchedLocation;
        switch (auth.status) {
          case SessionStatus.loading:
          case SessionStatus.restoreFailed:
            return path == '/splash' ? null : '/splash';
          case SessionStatus.signedOut:
            return path == '/login' ? null : '/login';
          case SessionStatus.signedIn:
            return path == '/login' || path == '/splash' ? '/clans' : null;
        }
      },
      routes: [
        GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
        GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
        GoRoute(path: '/clans', builder: (_, __) => const ClanScreen()),
        GoRoute(path: '/clans/:id', builder: (_, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null || id < 1) return const ClanScreen();
          return WorkspaceScreen(key: ValueKey(id), clanId: id);
        }),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(child: FilledButton(
          onPressed: () => context.go('/clans'), child: const Text('Về danh sách dòng họ'))),
      ),
    );
    auth.restore();
  }

  @override
  void dispose() {
    api.onExpired = null;
    router.dispose();
    auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: auth),
      Provider<WorkspaceRepository>.value(value: workspace),
    ],
    child: MaterialApp.router(title: 'VietLineage',
      debugShowCheckedModeBanner: false, theme: appTheme(), routerConfig: router),
  );
}
