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
  const HomeScreen({super.key, required this.clan, required this.onSelect});
  final Clan clan;
  final ValueChanged<WorkspaceTab> onSelect;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(AppSizes.page),
        children: [
          Card(
            color: AppColors.green,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.large),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    AppStrings.activeClan,
                    style: TextStyle(color: AppColors.goldSoft),
                  ),
                  const SizedBox(height: AppSizes.small),
                  Text(
                    clan.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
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
          ),
          const SizedBox(height: AppSizes.large),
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
