import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../application/auth/auth_controller.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return ListView(padding: const EdgeInsets.all(AppSizes.page), children: [
      const CircleAvatar(radius: AppSizes.avatarRadius,
        child: Icon(AppAssets.profileIcon, size: AppSizes.avatarRadius)),
      const SizedBox(height: AppSizes.medium),
      Text(auth.account?.fullName ?? '', textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge),
      Text(auth.account?.email ?? '', textAlign: TextAlign.center),
      const SizedBox(height: AppSizes.large),
      OutlinedButton(onPressed: auth.busy ? null : auth.logout,
        child: const Text(AppStrings.logout)),
    ]);
  }
}
