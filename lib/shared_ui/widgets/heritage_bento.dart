import 'package:flutter/material.dart';

import '../constants/app_assets.dart';
import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';

/// Equal-width rows at normal sizes; single column for large text.
class HeritageBento extends StatelessWidget {
  const HeritageBento({
    super.key,
    required this.children,
    this.minColumnWidth = AppSizes.bentoMinWidth,
  });

  final List<Widget> children;
  final double minColumnWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final twoColumns =
              constraints.maxWidth >= minColumnWidth * 2 + AppSizes.gap &&
                  MediaQuery.textScalerOf(context).scale(1) <=
                      AppSizes.bentoTextScaleLimit;
          if (!twoColumns) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSizes.gap),
                  children[i],
                ],
              ],
            );
          }
          return Column(
            children: [
              for (var i = 0; i < children.length; i += 2) ...[
                if (i > 0) const SizedBox(height: AppSizes.gap),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: children[i]),
                      const SizedBox(width: AppSizes.gap),
                      Expanded(
                        child: i + 1 < children.length
                            ? children[i + 1]
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ],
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
    this.ornament,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;
  final bool featured;
  final String? ornament;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: featured ? AppColors.green : AppColors.surface,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: featured
                  ? [AppColors.greenHighlight, AppColors.green]
                  : [AppColors.surface, AppColors.warmSurface],
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Opacity(
                    opacity: 0.09,
                    child: ornament == null
                        ? Icon(
                            icon,
                            size: AppSizes.decorationSize,
                            color: featured
                                ? AppColors.goldLight
                                : AppColors.goldText,
                          )
                        : Image.asset(
                            ornament!,
                            width: AppSizes.decorationSize,
                            height: AppSizes.decorationSize,
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                          ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSizes.medium),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(
                            icon,
                            size: AppSizes.avatarRadius,
                            color: featured
                                ? AppColors.goldLight
                                : AppColors.goldText,
                          ),
                          CircleAvatar(
                            radius: AppSizes.medium,
                            backgroundColor: featured
                                ? AppColors.greenHighlight
                                : AppColors.goldSoft,
                            foregroundColor: featured
                                ? AppColors.goldLight
                                : AppColors.goldText,
                            child: const Icon(AppAssets.nextIcon),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSizes.gap),
                      Text(
                        title,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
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
              ],
            ),
          ),
        ),
      );
}
