import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_routes.dart';
import '../../../application/clans/workspace_controller.dart';
import '../../../domain/models/clan.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen(
      {super.key,
      required this.clan,
      required this.onSelect,
      this.restorationAccess});
  final Clan clan;
  final Future<bool>? restorationAccess;
  final ValueChanged<WorkspaceTab> onSelect;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(AppSizes.page),
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            color: AppColors.green,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: AppSizes.heritageBannerRatio,
                  child: Image.asset(AppAssets.templePhoto,
                      fit: BoxFit.cover, excludeFromSemantics: true),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSizes.large),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        AppStrings.templeIllustration,
                        style: TextStyle(color: AppColors.goldSoft),
                      ),
                      const SizedBox(height: AppSizes.small),
                      const Text(
                        AppStrings.activeClan,
                        style: TextStyle(color: AppColors.goldSoft),
                      ),
                      const SizedBox(height: AppSizes.small),
                      Text(
                        clan.name,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                ),
                      ),
                      const SizedBox(height: AppSizes.small),
                      Text(
                        clan.description ?? AppStrings.workspaceDescription,
                        style: const TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: AppSizes.medium),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: AppColors.gold),
                        ),
                        onPressed: () => context.go(AppRoutes.clans),
                        icon: const Icon(AppAssets.clanIcon),
                        label: const Text(AppStrings.changeClan),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.large),
          Text(AppStrings.dashboardTitle,
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: AppSizes.medium),
          Text(
            AppStrings.quickAccess,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSizes.small),
          _QuickAccess(
            icon: AppAssets.treeIcon,
            title: AppStrings.familyTrees,
            description: AppStrings.genealogyHint,
            onTap: () => onSelect(WorkspaceTab.genealogy),
          ),
          _QuickAccess(
            icon: AppAssets.eventIcon,
            title: AppStrings.events,
            description: AppStrings.eventsHint,
            onTap: () => onSelect(WorkspaceTab.events),
          ),
          const SizedBox(height: AppSizes.large),
          Text(AppStrings.workspaceTools,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSizes.small),
          if (restorationAccess != null)
            FutureBuilder<bool>(
              future: restorationAccess,
              builder: (context, snapshot) => snapshot.connectionState ==
                          ConnectionState.done &&
                      snapshot.data == true
                  ? _QuickAccess(
                      icon: AppAssets.restorePhotoIcon,
                      title: AppStrings.restorePhoto,
                      description: AppStrings.restorePhotoSubtitle,
                      onTap: () =>
                          context.push<void>(AppRoutes.restoration(clan.id)),
                    )
                  : const SizedBox.shrink(),
            ),
          for (final (icon, title, subtitle, route) in [
            (
              Icons.volunteer_activism_outlined,
              AppStrings.donationFinance,
              AppStrings.donationFinanceIntro,
              AppRoutes.donations(clan.id)
            ),
            (
              AppAssets.libraryIcon,
              AppStrings.photoLibrary,
              AppStrings.memberLibraryIntro,
              AppRoutes.photoLibrary(clan.id)
            ),
            (
              AppAssets.noticesIcon,
              AppStrings.noticesTitle,
              AppStrings.noticesSubtitle,
              AppRoutes.notifications
            ),
            (
              AppAssets.noticesIcon,
              AppStrings.donationNotices,
              AppStrings.donationNoticeIntro,
              AppRoutes.donationNotices
            ),
            (
              AppAssets.feedbackIcon,
              AppStrings.feedbackTitle,
              AppStrings.feedbackSubtitle,
              AppRoutes.feedback(clan.id)
            ),
          ])
            _QuickAccess(
              icon: icon,
              title: title,
              description: subtitle,
              onTap: () => context.push<void>(route),
            ),
        ],
      );
}

class _QuickAccess extends StatelessWidget {
  const _QuickAccess({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title, description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.all(AppSizes.medium),
          leading: CircleAvatar(
            backgroundColor: AppColors.greenSoft,
            foregroundColor: AppColors.green,
            child: Icon(icon),
          ),
          title: Text(title),
          subtitle: Text(description),
          trailing: const Icon(AppAssets.nextIcon),
          onTap: onTap,
        ),
      );
}
