import 'dart:async';
import 'package:flutter/material.dart';
import '../../../domain/repositories/donation_notice_repository.dart';
import '../../../shared_ui/constants/app_colors.dart';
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
  const WorkspaceScreen({super.key, this.donationNotices});
  final DonationNoticeRepository? donationNotices;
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
            if (donationNotices case final repository?)
              _DonationInboxBell(repository: repository)
            else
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

class _DonationInboxBell extends StatefulWidget {
  const _DonationInboxBell({required this.repository});
  final DonationNoticeRepository repository;

  @override
  State<_DonationInboxBell> createState() => _DonationInboxBellState();
}

class _DonationInboxBellState extends State<_DonationInboxBell>
    with WidgetsBindingObserver {
  Timer? _timer;
  int? _unread;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          ModalRoute.of(context)?.isCurrent == true) {
        _refresh();
      }
    });
  }

  Future<void> _refresh() async {
    final repository = widget.repository;
    if (_loading || !repository.sessionActive) return;
    _loading = true;
    try {
      final count = await repository.unreadCount();
      if (mounted &&
          identical(widget.repository, repository) &&
          repository.sessionActive) {
        setState(() => _unread = count);
      }
    } catch (_) {
      if (mounted && identical(widget.repository, repository)) {
        setState(() => _unread = null);
      }
    } finally {
      _loading = false;
    }
  }

  @override
  void didUpdateWidget(covariant _DonationInboxBell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.repository, widget.repository)) {
      _unread = null;
      _refresh();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: _unread == null
            ? AppStrings.inbox
            : AppStrings.donationUnreadCount(_unread!),
        icon: Badge(
          isLabelVisible: widget.repository.sessionActive && (_unread ?? 0) > 0,
          backgroundColor: AppColors.danger,
          child: const Icon(AppAssets.notificationsIcon),
        ),
        onPressed: () async {
          await context.push<Object?>(AppRoutes.notifications);
          if (mounted) await _refresh();
        },
      );
}
