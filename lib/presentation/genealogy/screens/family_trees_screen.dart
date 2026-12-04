import 'package:flutter/material.dart';
import '../../../application/common/paged_controller.dart';
import '../../../domain/models/family_tree.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/paged_list.dart';

class FamilyTreesScreen extends StatelessWidget {
  const FamilyTreesScreen({super.key, required this.controller});
  final PagedController<FamilyTree> controller;

  @override
  Widget build(BuildContext context) => PagedList<FamilyTree>(
        controller: controller,
        emptyText: AppStrings.noTrees,
        header: Padding(
          padding: const EdgeInsets.only(bottom: AppSizes.medium),
          child: Text(
            AppStrings.familyTrees,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        itemBuilder: (_, tree) => Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(AppSizes.medium),
            leading: const CircleAvatar(
              backgroundColor: AppColors.greenSoft,
              foregroundColor: AppColors.green,
              child: Icon(AppAssets.treeIcon),
            ),
            title: Text(tree.name),
            subtitle: Text(tree.description ?? AppStrings.treeNumber(tree.id)),
          ),
        ),
      );
}
