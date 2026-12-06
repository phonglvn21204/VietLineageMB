import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';

enum StatusTone { neutral, pending, success, failure }

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, this.tone = StatusTone.neutral});

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      StatusTone.neutral => (AppColors.paper, AppColors.ink),
      StatusTone.pending => (AppColors.goldSoft, AppColors.goldText),
      StatusTone.success => (AppColors.greenSoft, AppColors.green),
      StatusTone.failure => (AppColors.dangerSoft, AppColors.heritageRed),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.gap,
          vertical: AppSizes.small,
        ),
        child: Text(label,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: foreground)),
      ),
    );
  }
}
