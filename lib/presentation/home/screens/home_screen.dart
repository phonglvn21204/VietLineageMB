import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_routes.dart';
import '../../../application/clans/workspace_controller.dart';
import '../../../domain/models/clan.dart';
import '../../../shared_ui/constants/app_assets.dart';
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
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 2.4,
                  child: Image.asset(AppAssets.templePhoto,
                      fit: BoxFit.cover, excludeFromSemantics: true),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSizes.medium),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(clan.name,
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: AppSizes.small),
                      Text(clan.description ?? AppStrings.workspaceDescription),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.large),
          Card(
              child: ListTile(
                  leading: const Icon(AppAssets.treeIcon),
                  title: const Text(AppStrings.familyTrees),
                  trailing: const Icon(AppAssets.nextIcon),
                  onTap: () => onSelect(WorkspaceTab.genealogy))),
          Card(
              child: ListTile(
                  leading: const Icon(AppAssets.eventIcon),
                  title: const Text(AppStrings.events),
                  trailing: const Icon(AppAssets.nextIcon),
                  onTap: () => onSelect(WorkspaceTab.events))),
          const SizedBox(height: AppSizes.large),
          Text(AppStrings.workspaceTools,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSizes.small),
          for (final (icon, title, subtitle, route) in [
            (
              AppAssets.libraryIcon,
              AppStrings.photoLibrary,
              AppStrings.memberLibraryIntro,
              AppRoutes.photoLibrary(clan.id)
            ),
            (
              AppAssets.restorePhotoIcon,
              AppStrings.restorePhoto,
              AppStrings.restorePhotoSubtitle,
              AppRoutes.restoration(clan.id)
            ),
            (
              AppAssets.noticesIcon,
              AppStrings.noticesTitle,
              AppStrings.noticesSubtitle,
              AppRoutes.notifications
            ),
            (
              AppAssets.feedbackIcon,
              AppStrings.feedbackTitle,
              AppStrings.feedbackSubtitle,
              AppRoutes.feedback(clan.id)
            ),
          ])
            Card(
                child: ListTile(
              leading: Icon(icon),
              title: Text(title),
              subtitle: Text(subtitle),
              trailing: const Icon(AppAssets.nextIcon),
              onTap: () => context.push<void>(route),
            )),
        ],
      );
}
