import 'package:flutter/material.dart';

import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/widgets/heritage_banner.dart';
import '../../events/widgets/guest_link_entry.dart';
import '../widgets/brand_header.dart';
import '../widgets/login_form.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final showBanner = MediaQuery.viewInsetsOf(context).bottom == 0 &&
        MediaQuery.sizeOf(context).height >= AppSizes.loginBannerMinHeight;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.large),
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: AppSizes.formMaxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const BrandHeader(),
                  if (showBanner) ...[
                    const SizedBox(height: AppSizes.medium),
                    const HeritageBanner(
                      asset: AppAssets.housePhoto,
                      sourceAspectRatio: AppSizes.webHousePhotoRatio,
                      aspectRatio: AppSizes.webHousePhotoRatio,
                    ),
                  ],
                  const SizedBox(height: AppSizes.section),
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(AppSizes.large),
                      child: LoginForm(),
                    ),
                  ),
                  const SizedBox(height: AppSizes.small),
                  const GuestLinkEntry(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
