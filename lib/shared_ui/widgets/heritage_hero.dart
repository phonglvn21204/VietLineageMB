import 'package:flutter/material.dart';

import '../constants/app_assets.dart';
import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';
import '../constants/app_strings.dart';

/// A flexible illustrated header; all photos here are bundled decoration.
class HeritageHero extends StatelessWidget {
  const HeritageHero({
    super.key,
    required this.title,
    required this.description,
    this.asset = AppAssets.templePhoto,
    this.illustrationLabel,
    this.minHeight = AppSizes.heroHeight,
  });

  final String title;
  final String description;
  final String asset;
  final String? illustrationLabel;
  final double minHeight;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(AppSizes.heroRadius),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(
              child: Image.asset(
                asset,
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
                cacheWidth: AppSizes.heroDecodeWidth,
                excludeFromSemantics: true,
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.green,
                      AppColors.heroScrim,
                      AppColors.heroEdge,
                    ],
                    stops: [0, 0.55, 1],
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.large),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: AppColors.goldLight,
                                fontSize: AppSizes.heroTitleSize,
                              ),
                    ),
                    const SizedBox(height: AppSizes.small),
                    Container(
                      width: AppSizes.compactLogoHeight,
                      height: AppSizes.accentThickness,
                      color: AppColors.gold,
                    ),
                    const SizedBox(height: AppSizes.gap),
                    Text(
                      description,
                      style: const TextStyle(color: Colors.white),
                    ),
                    if (illustrationLabel != null) ...[
                      const SizedBox(height: AppSizes.small),
                      Text(
                        illustrationLabel!,
                        style: const TextStyle(
                          color: AppColors.goldSoft,
                          fontSize: AppSizes.labelSize,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

/// Official logo; no synthetic account or clan identity.
class HeritageBrand extends StatelessWidget {
  const HeritageBrand({super.key});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            AppAssets.brandLogo,
            width: AppSizes.compactLogoHeight,
            height: AppSizes.compactLogoHeight,
            excludeFromSemantics: true,
          ),
          const SizedBox(width: AppSizes.small),
          Flexible(
            child: Text(
              AppStrings.appName,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.goldSoft,
                    fontWeight: FontWeight.w700,
                  ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
}
