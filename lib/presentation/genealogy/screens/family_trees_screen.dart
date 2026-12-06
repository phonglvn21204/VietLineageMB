import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_routes.dart';
import '../../../application/common/paged_controller.dart';
import '../../../domain/models/family_tree.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import '../../../shared_ui/widgets/heritage_hero.dart';

class FamilyTreesScreen extends StatelessWidget {
  const FamilyTreesScreen({super.key, required this.controller});
  final PagedController<FamilyTree> controller;

  @override
  Widget build(BuildContext context) => PagedList<FamilyTree>(
        controller: controller,
        emptyText: AppStrings.noTrees,
        header: const Padding(
          padding: EdgeInsets.only(bottom: AppSizes.medium),
          child: HeritageHero(
            title: AppStrings.familyTrees,
            description: AppStrings.genealogyHint,
            illustrationLabel: AppStrings.templeIllustration,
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
            subtitle: Text(
              tree.description ?? AppStrings.openFamilyTreeHint,
            ),
            trailing: const Icon(AppAssets.nextIcon),
            onTap: () => GoRouter.maybeOf(context)?.push(
              AppRoutes.familyTree(tree.clanId, tree.id),
            ),
          ),
        ),
      );
}
