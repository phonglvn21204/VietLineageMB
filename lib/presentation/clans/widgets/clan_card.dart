import 'package:flutter/material.dart';
import '../../../domain/models/clan.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class ClanCard extends StatelessWidget {
  const ClanCard({super.key, required this.clan, required this.onTap});
  final Clan clan;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final largeText =
        MediaQuery.textScalerOf(context).scale(AppSizes.labelSize) >
            AppSizes.bodySize;
    const avatar = CircleAvatar(
      radius: AppSizes.avatarRadius,
      backgroundColor: AppColors.goldSoft,
      foregroundColor: AppColors.goldText,
      child: Padding(
        padding: EdgeInsets.all(AppSizes.small),
        child: Image(
          image: AssetImage(AppAssets.banyanIllustration),
          excludeFromSemantics: true,
          fit: BoxFit.contain,
        ),
      ),
    );
    final name = Text(
      clan.name,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: AppColors.green,
          ),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.surface, AppColors.warmSurface],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (largeText) ...[
                const Align(alignment: Alignment.centerLeft, child: avatar),
                const SizedBox(height: AppSizes.small),
                name,
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    avatar,
                    const SizedBox(width: AppSizes.gap),
                    Expanded(child: name),
                  ],
                ),
              if (clan.description != null) ...[
                const SizedBox(height: AppSizes.small),
                Text(clan.description!),
              ],
              const SizedBox(height: AppSizes.gap),
              FilledButton(
                onPressed: onTap,
                child: const Text(AppStrings.openClan),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
