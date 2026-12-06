import 'package:flutter/material.dart';
import '../../../application/clans/workspace_controller.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_strings.dart';

class WorkspaceNavigation extends StatelessWidget {
  const WorkspaceNavigation(
      {super.key, required this.tab, required this.onSelect});
  final WorkspaceTab tab;
  final ValueChanged<WorkspaceTab> onSelect;
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(color: AppColors.paper),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.gap,
            AppSizes.tiny,
            AppSizes.gap,
            AppSizes.tiny,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSizes.navigationRadius),
            child: _navigation(context),
          ),
        ),
      );

  Widget _navigation(BuildContext context) => NavigationBar(
        height: MediaQuery.textScalerOf(context).scale(AppSizes.labelSize) >
                AppSizes.bodySize
            ? AppSizes.navigationLargeTextHeight
            : AppSizes.navigationHeight,
        labelBehavior:
            MediaQuery.textScalerOf(context).scale(AppSizes.labelSize) >
                    AppSizes.bodySize
                ? NavigationDestinationLabelBehavior.onlyShowSelected
                : NavigationDestinationLabelBehavior.alwaysShow,
        selectedIndex: tab.index,
        onDestinationSelected: (index) => onSelect(WorkspaceTab.values[index]),
        destinations: const [
          NavigationDestination(
              icon: Icon(AppAssets.homeIcon, size: AppSizes.navigationIconSize),
              label: AppStrings.home),
          NavigationDestination(
              icon: Icon(AppAssets.treeIcon, size: AppSizes.navigationIconSize),
              label: AppStrings.genealogy),
          NavigationDestination(
              icon:
                  Icon(AppAssets.eventIcon, size: AppSizes.navigationIconSize),
              label: AppStrings.events),
          NavigationDestination(
              icon: Icon(AppAssets.profileIcon,
                  size: AppSizes.navigationIconSize),
              label: AppStrings.profile),
        ],
      );
}
