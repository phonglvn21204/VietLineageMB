import 'package:flutter/material.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.showTagline = true});
  final bool showTagline;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Image.asset(
            AppAssets.brandLogo,
            height: AppSizes.logoHeight,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
          const SizedBox(height: AppSizes.small),
          const Text(
            AppStrings.appName,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppSizes.brandText,
              fontWeight: FontWeight.bold,
              color: AppColors.green,
            ),
          ),
          if (showTagline)
            const Text(AppStrings.tagline, textAlign: TextAlign.center),
        ],
      );
}
