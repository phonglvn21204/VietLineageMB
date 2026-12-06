import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_routes.dart';
import '../../../application/auth/register_controller.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/validation_utils.dart';
import '../../../shared_ui/widgets/app_button.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _email;
  final _otp = TextEditingController();

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail ?? '');
  }

  @override
  void dispose() {
    _email.dispose();
    _otp.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_form.currentState?.validate() != true) {
      return;
    }
    FocusScope.of(context).unfocus();
    final ok = await context.read<RegisterController>().verifyEmail(
          email: _email.text,
          otp: _otp.text,
        );
    if (!mounted || !ok) {
      return;
    }
    context.go(AppRoutes.loginWithNotice('verified'));
  }

  Future<void> _resend() async {
    if (ValidationUtils.email(_email.text) != null) {
      _form.currentState?.validate();
      return;
    }
    final sent =
        await context.read<RegisterController>().resendOtp(_email.text);
    if (mounted && sent) _otp.clear();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<RegisterController>();
    final displayEmail = _email.text.trim().isEmpty
        ? AppStrings.email.toLowerCase()
        : _email.text.trim();
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.verifyEmailTitle),
        leading: IconButton(
          tooltip: AppStrings.login,
          icon: const Icon(AppAssets.backIcon),
          onPressed: controller.busy ? null : () => context.go(AppRoutes.login),
        ),
      ),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: Center(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppSizes.large),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: AppSizes.formMaxWidth),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.medium),
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            AppStrings.verifyEmailTitle,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: AppSizes.small),
                          Text(AppStrings.verifyEmailIntro(displayEmail)),
                          const SizedBox(height: AppSizes.medium),
                          TextFormField(
                            controller: _email,
                            enabled: !controller.busy,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: AppStrings.email,
                              prefixIcon: Icon(AppAssets.emailIcon),
                            ),
                            validator: ValidationUtils.email,
                          ),
                          const SizedBox(height: AppSizes.gap),
                          TextFormField(
                            controller: _otp,
                            enabled: !controller.busy,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            maxLength: 6,
                            decoration: const InputDecoration(
                              labelText: AppStrings.otpCodeLabel,
                              prefixIcon: Icon(AppAssets.keyIcon),
                              counterText: '',
                            ),
                            validator: ValidationUtils.otp6,
                          ),
                          if (controller.info != null)
                            Padding(
                              padding: const EdgeInsets.only(top: AppSizes.gap),
                              child: Text(
                                controller.info!,
                                style: const TextStyle(color: AppColors.green),
                              ),
                            ),
                          if (controller.error != null)
                            Padding(
                              padding: const EdgeInsets.only(top: AppSizes.gap),
                              child: Text(
                                controller.error!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          const SizedBox(height: AppSizes.page),
                          AppButton(
                            label: AppStrings.verifyNow,
                            busy: controller.busy,
                            onPressed: _submit,
                          ),
                          const SizedBox(height: AppSizes.small),
                          OutlinedButton(
                            onPressed:
                                controller.busy || controller.resendSeconds > 0
                                    ? null
                                    : _resend,
                            child: Text(controller.resendSeconds > 0
                                ? AppStrings.resendOtpIn(
                                    controller.resendSeconds)
                                : AppStrings.resendOtp),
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
      ),
    );
  }
}
