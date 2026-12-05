import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../application/auth/auth_controller.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return ListView(
      padding: const EdgeInsets.all(AppSizes.page),
      children: [
        Text(AppStrings.profile,
            style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: AppSizes.medium),
        Card(
          color: AppColors.green,
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.large),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: AppSizes.avatarRadius,
                  backgroundColor: AppColors.goldSoft,
                  foregroundColor: AppColors.green,
                  child:
                      Icon(AppAssets.profileIcon, size: AppSizes.avatarRadius),
                ),
                const SizedBox(height: AppSizes.medium),
                Text(
                  auth.account?.fullName ?? '',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                      ),
                ),
                Text(
                  auth.account?.email ?? '',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.goldSoft),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSizes.medium),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.danger,
            side: const BorderSide(color: AppColors.danger),
          ),
          onPressed: auth.busy ? null : auth.logout,
          icon: const Icon(AppAssets.logoutIcon),
          label: const Text(AppStrings.logout),
        ),
      ],
    );
  }
}
