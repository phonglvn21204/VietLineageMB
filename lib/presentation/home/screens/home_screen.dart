import 'package:flutter/material.dart';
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
    padding: const EdgeInsets.all(AppSizes.page), children: [
      Text(clan.name, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: AppSizes.small),
      Text(clan.description ?? AppStrings.workspaceDescription),
      const SizedBox(height: AppSizes.large),
      Card(child: ListTile(leading: const Icon(AppAssets.treeIcon),
        title: const Text(AppStrings.familyTrees), trailing: const Icon(Icons.chevron_right),
        onTap: () => onSelect(WorkspaceTab.genealogy))),
      Card(child: ListTile(leading: const Icon(AppAssets.eventIcon),
        title: const Text(AppStrings.events), trailing: const Icon(Icons.chevron_right),
        onTap: () => onSelect(WorkspaceTab.events))),
    ],
  );
}
