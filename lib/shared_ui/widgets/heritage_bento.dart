import 'package:flutter/material.dart';

import '../constants/app_assets.dart';
import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';

/// Content-led tiles avoid fixed heights when accessibility text grows.
class HeritageBento extends StatelessWidget {
  const HeritageBento({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final twoColumns =
              constraints.maxWidth >=
                  AppSizes.bentoMinWidth * 2 + AppSizes.gap &&
              MediaQuery.textScalerOf(context).scale(1) <=
                  AppSizes.bentoTextScaleLimit;
          final width = twoColumns
              ? (constraints.maxWidth - AppSizes.gap) / 2
              : constraints.maxWidth;
          return Wrap(
            spacing: AppSizes.gap,
            runSpacing: AppSizes.gap,
            children: [
              for (final child in children) SizedBox(width: width, child: child),
            ],
          );
        },
      );
}

class HeritageBentoTile extends StatelessWidget {
  const HeritageBentoTile({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    this.featured = false,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;
  final bool featured;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: featured ? AppColors.green : AppColors.surface,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.medium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CircleAvatar(
                      backgroundColor:
                          featured ? AppColors.goldSoft : AppColors.greenSoft,
                      foregroundColor: AppColors.green,
                      child: Icon(icon),
                    ),
                    Icon(
                      AppAssets.nextIcon,
                      color: featured ? AppColors.goldSoft : AppColors.goldText,
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.medium),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: featured ? Colors.white : AppColors.green,
                      ),
                ),
                const SizedBox(height: AppSizes.small),
                Text(
                  description,
                  style: TextStyle(
                    color: featured
                        ? AppColors.goldSoft
                        : AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
