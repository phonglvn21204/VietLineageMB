import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/heritage_hero.dart';
import '../../events/widgets/guest_link_entry.dart';
import '../widgets/login_form.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key, this.notice});

  static const bannerKey = ValueKey('login-heritage-banner');

  final String? notice;

  String? _noticeMessage() => switch (notice) {
        'verified' => AppStrings.emailVerifiedSuccess,
        'reset' => AppStrings.resetPasswordSuccess,
        'password' => AppStrings.passwordChangedRelogin,
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final showBanner = MediaQuery.viewInsetsOf(context).bottom == 0 &&
        MediaQuery.sizeOf(context).height >= AppSizes.loginBannerMinHeight;
    final noticeText = _noticeMessage();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          backgroundColor: AppColors.green,
          body: SafeArea(
            child: ColoredBox(
              color: AppColors.paper,
              child: SingleChildScrollView(
                child: Center(
                  child: ConstrainedBox(
                    constraints:
                        const BoxConstraints(maxWidth: AppSizes.formMaxWidth),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const ColoredBox(
                          color: AppColors.green,
                          child: Padding(
                            padding: EdgeInsets.all(AppSizes.medium),
                            child: Center(child: HeritageBrand()),
                          ),
                        ),
                        if (showBanner)
                          Image.asset(
                            AppAssets.housePhoto,
                            key: bannerKey,
                            height: AppSizes.heroHeight,
                            fit: BoxFit.cover,
                            cacheWidth: AppSizes.heroDecodeWidth,
                            excludeFromSemantics: true,
                          ),
                        Card(
                          key: const ValueKey('login-panel'),
                          margin: const EdgeInsets.all(AppSizes.medium),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSizes.large),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (noticeText != null) ...[
                                  Container(
                                    padding:
                                        const EdgeInsets.all(AppSizes.medium),
                                    decoration: BoxDecoration(
                                      color: AppColors.greenSoft,
                                      borderRadius: BorderRadius.circular(
                                          AppSizes.radius),
                                      border:
                                          Border.all(color: AppColors.green),
                                    ),
                                    child: Text(
                                      noticeText,
                                      style: const TextStyle(
                                          color: AppColors.green),
                                    ),
                                  ),
                                  const SizedBox(height: AppSizes.medium),
                                ],
                                const LoginForm(),
                                const SizedBox(height: AppSizes.gap),
                                const GuestLinkEntry(),
                                if (showBanner)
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
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
