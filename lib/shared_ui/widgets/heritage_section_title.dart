import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';

class HeritageSectionTitle extends StatelessWidget {
  const HeritageSectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: AppSizes.accentThickness,
            height: AppSizes.large,
            decoration: BoxDecoration(
              color: AppColors.gold,
              borderRadius: BorderRadius.circular(AppSizes.small),
            ),
          ),
          const SizedBox(width: AppSizes.small),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.green,
                  ),
            ),
          ),
        ],
      );
}
