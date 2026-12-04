import 'package:flutter/material.dart';
import '../../../application/clans/workspace_controller.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class WorkspaceNavigation extends StatelessWidget {
  const WorkspaceNavigation(
      {super.key, required this.tab, required this.onSelect});
  final WorkspaceTab tab;
  final ValueChanged<WorkspaceTab> onSelect;
  @override
  Widget build(BuildContext context) => NavigationBar(
        labelBehavior:
            MediaQuery.textScalerOf(context).scale(AppSizes.labelSize) >
                    AppSizes.bodySize
                ? NavigationDestinationLabelBehavior.onlyShowSelected
                : NavigationDestinationLabelBehavior.alwaysShow,
        selectedIndex: tab.index,
        onDestinationSelected: (index) => onSelect(WorkspaceTab.values[index]),
        destinations: const [
          NavigationDestination(
              icon: Icon(AppAssets.homeIcon), label: AppStrings.home),
          NavigationDestination(
              icon: Icon(AppAssets.treeIcon), label: AppStrings.genealogy),
          NavigationDestination(
              icon: Icon(AppAssets.eventIcon), label: AppStrings.events),
          NavigationDestination(
              icon: Icon(AppAssets.profileIcon), label: AppStrings.profile),
        ],
      );
}
