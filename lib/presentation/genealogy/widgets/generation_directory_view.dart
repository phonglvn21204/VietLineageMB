import 'package:flutter/material.dart';

import '../../../domain/genealogy/tree_layout_engine.dart';
import '../../../domain/models/family_graph.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class GenerationDirectoryView extends StatelessWidget {
  const GenerationDirectoryView({
    super.key,
    required this.layout,
    required this.focusMemberId,
    required this.onSelectNode,
  });

  final TreeLayoutResult layout;
  final int? focusMemberId;
  final ValueChanged<FamilyGraphNode> onSelectNode;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSizes.medium),
      itemCount: layout.generations.length,
      itemBuilder: (context, index) {
        final group = layout.generations[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSizes.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.gap,
                      vertical: AppSizes.tiny,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.greenSoft,
                      borderRadius: BorderRadius.circular(AppSizes.radius),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      AppStrings.generationTitle(group.generation),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: AppColors.green,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  const SizedBox(width: AppSizes.small),
                  Expanded(
                    child: Text(
                      AppStrings.generationCount(group.nodes.length),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.secondaryText,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.small),
              for (final placed in group.nodes)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSizes.small),
                  child: Card(
                    color: placed.node.id == focusMemberId
                        ? AppColors.goldSoft
                        : null,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.medium,
                        vertical: AppSizes.tiny,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: placed.node.gender == 'FEMALE'
                            ? AppColors.dangerSoft
                            : AppColors.greenSoft,
                        foregroundColor: placed.node.gender == 'FEMALE'
                            ? AppColors.heritageRed
                            : AppColors.green,
                        child: const Icon(AppAssets.profileIcon),
                      ),
                      title: Text(
                        placed.node.fullName,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      subtitle: Text(
                        [
                          AppStrings.genderDisplay(placed.node.gender),
                          AppStrings.lifeStatusDisplay(placed.node.lifeStatus),
                          if (placed.node.lifespanLabel.isNotEmpty)
                            placed.node.lifespanLabel,
                        ].join(' · '),
                      ),
                      trailing: const Icon(AppAssets.nextIcon),
                      onTap: () => onSelectNode(placed.node),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
