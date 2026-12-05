import 'package:flutter/material.dart';

import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class ClanHeader extends StatelessWidget {
  const ClanHeader({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSizes.medium),
        child: Card(
          color: AppColors.surface,
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.large),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Image.asset(
                  AppAssets.banyanIllustration,
                  height: AppSizes.logoHeight,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
                const SizedBox(height: AppSizes.medium),
                Text(
                  AppStrings.greeting(name),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSizes.small),
                const Text(
                  AppStrings.chooseClanHint,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.secondaryText),
                ),
              ],
            ),
          ),
        ),
      );
}
