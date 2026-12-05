import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../application/auth/auth_controller.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/heritage_section_title.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return ListView(
      padding: const EdgeInsets.all(AppSizes.medium),
      children: [
        const HeritageSectionTitle(AppStrings.profile),
        const SizedBox(height: AppSizes.gap),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                      bottom: AppSizes.avatarRadius,
                    ),
                    child: Image.asset(
                      AppAssets.templePhoto,
                      width: double.infinity,
                      height: AppSizes.profileCoverHeight,
                      cacheWidth: AppSizes.heroDecodeWidth,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const CircleAvatar(
                    radius: AppSizes.avatarRadius + AppSizes.small,
                    backgroundColor: AppColors.surface,
                    child: CircleAvatar(
                      radius: AppSizes.avatarRadius,
                      backgroundColor: AppColors.goldSoft,
                      foregroundColor: AppColors.green,
                      child: Icon(
                        AppAssets.profileIcon,
                        size: AppSizes.avatarRadius,
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(AppSizes.large),
                child: Column(
                  children: [
                    Text(
                      auth.account?.fullName ?? '',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSizes.small),
                    Text(
                      auth.account?.email ?? '',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.secondaryText),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.gap),
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppColors.dangerSoft,
              foregroundColor: AppColors.danger,
              child: Icon(AppAssets.logoutIcon),
            ),
            title: const Text(
              AppStrings.logout,
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
            trailing: const Icon(AppAssets.nextIcon),
            enabled: !auth.busy,
            onTap: auth.busy ? null : auth.logout,
          ),
        ),
        const SizedBox(height: AppSizes.section),
        Opacity(
          opacity: 0.18,
          child: Image.asset(
            AppAssets.banyanIllustration,
            height: AppSizes.decorationSize,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
      ],
    );
  }
}
