import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_routes.dart';
import '../../../shared_ui/constants/subscription_strings.dart';
import '../../../application/clans/workspace_controller.dart';
import '../../../domain/models/clan.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/heritage_bento.dart';
import '../../../shared_ui/widgets/heritage_hero.dart';
import '../../../shared_ui/widgets/heritage_section_title.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.clan,
    required this.onSelect,
    this.accountName,
    this.restorationAccess,
  });
  final Clan clan;
  final String? accountName;
  final Future<bool>? restorationAccess;
  final ValueChanged<WorkspaceTab> onSelect;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(AppSizes.page),
        children: [
          const HeritageHero(
            title: AppStrings.homeWelcome,
            description: AppStrings.tagline,
            illustrationLabel: AppStrings.templeIllustration,
          ),
          const SizedBox(height: AppSizes.gap),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.medium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (accountName != null && accountName!.isNotEmpty) ...[
                    Text(
                      AppStrings.greeting(accountName!),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSizes.gap),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const CircleAvatar(
                        radius: AppSizes.avatarRadius,
                        backgroundColor: AppColors.green,
                        child: Padding(
                          padding: EdgeInsets.all(AppSizes.small),
                          child: Image(
                            image: AssetImage(AppAssets.banyanIllustration),
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSizes.gap),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(AppStrings.activeClan),
                            Text(
                              clan.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(color: AppColors.green),
                            ),
                            Text(
                              clan.description ??
                                  AppStrings.workspaceDescription,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.small),
                  OutlinedButton.icon(
                    onPressed: () => context.go(AppRoutes.clans),
                    icon: const Icon(AppAssets.clanIcon),
                    label: const Text(AppStrings.changeClan),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSizes.medium),
          const HeritageSectionTitle(AppStrings.quickAccess),
          const SizedBox(height: AppSizes.gap),
          HeritageBento(
            children: [
              HeritageBentoTile(
                icon: AppAssets.treeIcon,
                title: AppStrings.familyTrees,
                description: AppStrings.genealogyHint,
                featured: true,
                ornament: AppAssets.banyanIllustration,
                onTap: () => onSelect(WorkspaceTab.genealogy),
              ),
              HeritageBentoTile(
                icon: AppAssets.eventIcon,
                title: AppStrings.events,
                description: AppStrings.eventsHint,
                onTap: () => onSelect(WorkspaceTab.events),
              ),
              HeritageBentoTile(
                icon: Icons.volunteer_activism_outlined,
                title: AppStrings.donationFinance,
                description: AppStrings.donationFinanceIntro,
                onTap: () => context.push<void>(AppRoutes.donations(clan.id)),
              ),
              HeritageBentoTile(
                icon: AppAssets.libraryIcon,
                title: AppStrings.photoLibrary,
                description: AppStrings.memberLibraryIntro,
                featured: true,
                onTap: () =>
                    context.push<void>(AppRoutes.photoLibrary(clan.id)),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.large),
          const HeritageSectionTitle(AppStrings.workspaceTools),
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
              Icons.workspace_premium_outlined,
              SubscriptionStrings.title,
              SubscriptionStrings.intro,
              AppRoutes.subscription(clan.id)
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
