import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_routes.dart';
import '../../../application/clans/workspace_controller.dart';
import '../../../application/auth/auth_controller.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../../shared_ui/widgets/heritage_hero.dart';
import '../../events/screens/events_screen.dart';
import '../../genealogy/screens/family_trees_screen.dart';
import '../../home/screens/home_screen.dart';
import '../../profile/screens/profile_screen.dart';
import '../widgets/workspace_navigation.dart';

class WorkspaceScreen extends StatelessWidget {
  const WorkspaceScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final workspace = context.watch<WorkspaceController>();
    final clan = workspace.clan;
    final returnsHome = workspace.tab == WorkspaceTab.genealogy ||
        workspace.tab == WorkspaceTab.events;
    return PopScope<Object?>(
      canPop: !returnsHome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && returnsHome) workspace.selectTab(WorkspaceTab.home);
      },
      child: Scaffold(
        appBar: AppBar(
          title: workspace.tab == WorkspaceTab.home
              ? const HeritageBrand()
              : Text(
                  clan?.name ?? AppStrings.workspace,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
          actions: [
            IconButton(
              tooltip: AppStrings.inbox,
              icon: const Icon(AppAssets.notificationsIcon),
              onPressed: () => context.push<Object?>(AppRoutes.notifications),
            ),
          ],
          leading: IconButton(
            tooltip: returnsHome ? AppStrings.home : AppStrings.changeClan,
            icon: const Icon(AppAssets.backIcon),
            onPressed: () {
              if (returnsHome) {
                workspace.selectTab(WorkspaceTab.home);
              } else {
                context.go(AppRoutes.clans);
              }
            },
          ),
        ),
        body: SafeArea(
          child: _WorkspaceBody(
            key: ValueKey(workspace.clanId),
            workspace: workspace,
          ),
        ),
        bottomNavigationBar: clan == null || workspace.error != null
            ? null
            : WorkspaceNavigation(
                tab: workspace.tab,
                onSelect: workspace.selectTab,
              ),
      ),
    );
  }
}

class _WorkspaceBody extends StatefulWidget {
  const _WorkspaceBody({super.key, required this.workspace});
  final WorkspaceController workspace;

  @override
  State<_WorkspaceBody> createState() => _WorkspaceBodyState();
}

class _WorkspaceBodyState extends State<_WorkspaceBody> {
  bool _eventsVisited = false;
  @override
  Widget build(BuildContext context) {
    final workspace = widget.workspace;
    if (workspace.tab == WorkspaceTab.events) _eventsVisited = true;
    final clan = workspace.clan;
    if (workspace.loading) return const Center(child: LoadingView());
    if (workspace.error != null || clan == null) {
      return Center(
          child: SingleChildScrollView(
              child: ErrorRetryView(
                  message: workspace.error ?? AppStrings.unknownError,
                  onRetry: workspace.open)));
    }
    return IndexedStack(index: workspace.tab.index, children: [
      HomeScreen(
        clan: clan,
        accountName: context.watch<AuthController>().account?.fullName,
        onSelect: workspace.selectTab,
        restorationAccess: workspace.restorationAccess,
      ),
      FamilyTreesScreen(controller: workspace.trees),
      if (_eventsVisited)
        EventsScreen(clanId: workspace.clanId)
      else
        const SizedBox.shrink(),
      const ProfileScreen(),
    ]);
  }
}
