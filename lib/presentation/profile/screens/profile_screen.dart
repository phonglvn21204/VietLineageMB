import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_routes.dart';
import '../../../application/auth/auth_controller.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/heritage_section_title.dart';
import '../../auth/widgets/confirm_logout.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final account = auth.account;
    final avatar = account?.avatarUrl;
    final hasAvatar = avatar != null && avatar.trim().isNotEmpty;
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
                  CircleAvatar(
                    radius: AppSizes.avatarRadius + AppSizes.small,
                    backgroundColor: AppColors.surface,
                    child: CircleAvatar(
                      radius: AppSizes.avatarRadius,
                      backgroundColor: AppColors.goldSoft,
                      foregroundColor: AppColors.green,
                      // The icon stays underneath the photo, so a broken
                      // link still shows a person instead of a blank disc.
                      foregroundImage: hasAvatar ? NetworkImage(avatar) : null,
                      onForegroundImageError: hasAvatar ? (_, __) {} : null,
                      child: const Icon(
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
                      account?.fullName ?? '',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSizes.small),
                    Text(
                      account?.email ?? '',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.secondaryText),
                    ),
                    if (account != null) ...[
                      const SizedBox(height: AppSizes.small),
                      Wrap(
                        spacing: AppSizes.small,
                        runSpacing: AppSizes.tiny,
                        alignment: WrapAlignment.center,
                        children: [
                          _StatusPill(
                            label: account.emailVerified
                                ? AppStrings.emailVerifiedBadge
                                : AppStrings.emailUnverifiedBadge,
                            verified: account.emailVerified,
                          ),
                          _StatusPill(
                            label: account.phoneVerified
                                ? AppStrings.phoneVerifiedBadge
                                : AppStrings.phoneUnverifiedBadge,
                            verified: account.phoneVerified,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.gap),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(AppAssets.editIcon),
                title: const Text(AppStrings.editProfile),
                trailing: const Icon(AppAssets.nextIcon),
                onTap: () =>
                    GoRouter.maybeOf(context)?.push(AppRoutes.editProfile),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(AppAssets.passwordIcon),
                title: const Text(AppStrings.changePasswordTitle),
                trailing: const Icon(AppAssets.nextIcon),
                onTap: () =>
                    GoRouter.maybeOf(context)?.push(AppRoutes.changePassword),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(AppAssets.phoneIcon),
                title: const Text(AppStrings.verifyPhoneTitle),
                subtitle: Text(
                  account?.phone?.trim().isNotEmpty == true
                      ? account!.phone!
                      : AppStrings.notUpdated,
                ),
                trailing: const Icon(AppAssets.nextIcon),
                onTap: () =>
                    GoRouter.maybeOf(context)?.push(AppRoutes.phoneVerify),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(AppAssets.clanIcon),
                title: const Text(AppStrings.joinClan),
                trailing: const Icon(AppAssets.nextIcon),
                onTap: () =>
                    GoRouter.maybeOf(context)?.push(AppRoutes.joinClan),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.gap),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.small),
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger),
              ),
              onPressed: auth.busy ? null : () => confirmLogout(context),
              icon: const Icon(AppAssets.logoutIcon),
              label: const Text(AppStrings.logout),
            ),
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

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.verified});

  final String label;
  final bool verified;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.small,
          vertical: AppSizes.tiny,
        ),
        decoration: BoxDecoration(
          color: verified ? AppColors.greenSoft : AppColors.goldSoft,
          borderRadius: BorderRadius.circular(AppSizes.radius),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: verified ? AppColors.green : AppColors.goldText,
              ),
        ),
      );
}
