import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../application/auth/auth_controller.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../widgets/brand_header.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return Scaffold(body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSizes.large),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const BrandHeader(showTagline: false),
        const SizedBox(height: AppSizes.medium),
        if (auth.status == SessionStatus.restoreFailed) ...[
          ErrorRetryView(message: auth.error ?? AppStrings.restoreFailed,
            onRetry: auth.busy ? null : auth.restore),
          TextButton(onPressed: auth.busy ? null : auth.logout,
            child: const Text(AppStrings.loginAgain)),
        ] else const LoadingView(),
      ]),
    ))));
  }
}
