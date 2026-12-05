import 'package:flutter/material.dart';
import '../../../application/common/paged_controller.dart';
import '../../../domain/models/family_tree.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import '../../../shared_ui/widgets/heritage_banner.dart';

class FamilyTreesScreen extends StatelessWidget {
  const FamilyTreesScreen({super.key, required this.controller});
  final PagedController<FamilyTree> controller;

  @override
  Widget build(BuildContext context) => PagedList<FamilyTree>(
        controller: controller,
        emptyText: AppStrings.noTrees,
        header: Padding(
          padding: const EdgeInsets.only(bottom: AppSizes.medium),
          child: Card(
            color: AppColors.green,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.medium),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      AppStrings.familyTrees,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: AppSizes.small),
                  const SizedBox(
                    width: AppSizes.logoHeight,
                    child: HeritageBanner(
                      asset: AppAssets.banyanIllustration,
                      sourceAspectRatio: 1,
                      aspectRatio: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        itemBuilder: (context, tree) => Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(AppSizes.medium),
            leading: const CircleAvatar(
              backgroundColor: AppColors.goldSoft,
              foregroundColor: AppColors.goldText,
              child: Icon(AppAssets.treeIcon),
            ),
            title: Text(
              tree.name,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: Text(tree.description ?? AppStrings.treeNumber(tree.id)),
          ),
        ),
      );
}
