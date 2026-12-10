import 'package:flutter/material.dart';

import '../../../application/genealogy/tree_graph_controller.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class BranchGraphControls extends StatelessWidget {
  const BranchGraphControls({super.key, required this.controller});

  final TreeGraphController controller;

  @override
  Widget build(BuildContext context) {
    final markers = controller.branchMarkers;
    final more = controller.hasMoreBranchRoots;
    final disabled = controller.loading || controller.branchBusy;
    final message = controller.branchError;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (markers.isEmpty && !more)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSizes.small),
              child: Text(AppStrings.graphBranchEmpty),
            )
          else
            SizedBox(
              height: kMinInteractiveDimension,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: markers.length + (more ? 1 : 0),
                separatorBuilder: (_, __) =>
                    const SizedBox(width: AppSizes.small),
                itemBuilder: (context, index) {
                  if (index == markers.length) {
                    return ActionChip(
                      label: const Text(AppStrings.graphMoreBranchRoots),
                      onPressed:
                          disabled ? null : controller.loadMoreBranchRoots,
                    );
                  }
                  final branch = markers[index];
                  final expanded = controller.isBranchOpen(branch.id);
                  return Tooltip(
                    message:
                        AppStrings.graphBranchAction(branch.name, expanded),
                    child: FilterChip(
                      selected: expanded,
                      label: Text(branch.name),
                      onSelected: disabled || (!branch.expandable && !expanded)
                          ? null
                          : (_) => controller.toggleBranch(branch),
                    ),
                  );
                },
              ),
            ),
          if (message != null)
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}
