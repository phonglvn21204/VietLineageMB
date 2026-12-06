import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_routes.dart';
import '../../../application/auth/forgot_password_controller.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/validation_utils.dart';
import '../../../shared_ui/widgets/app_button.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _otp = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _email.dispose();
    _otp.dispose();
    _newPassword.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_form.currentState?.validate() != true) {
      return;
    }
    FocusScope.of(context).unfocus();
    final controller = context.read<ForgotPasswordController>();
    switch (controller.step) {
      case ForgotPasswordStep.email:
        final sent = await controller.sendResetOtp(_email.text);
        if (mounted && sent) _otp.clear();
        return;
      case ForgotPasswordStep.otp:
        await controller.verifyOtp(_otp.text);
        return;
      case ForgotPasswordStep.newPassword:
        final ok = await controller.resetPassword(_newPassword.text);
        if (!mounted || !ok) {
          return;
        }
        GoRouter.maybeOf(context)?.go(AppRoutes.loginWithNotice('reset'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ForgotPasswordController>();
    final subtitle = switch (controller.step) {
      ForgotPasswordStep.email => AppStrings.forgotPasswordEmailHint,
      ForgotPasswordStep.otp => AppStrings.resetOtpStepHint,
      ForgotPasswordStep.newPassword => AppStrings.resetPasswordStepHint,
    };
    final actionLabel = switch (controller.step) {
      ForgotPasswordStep.email => AppStrings.sendResetOtp,
      ForgotPasswordStep.otp => AppStrings.verifyResetOtp,
      ForgotPasswordStep.newPassword => AppStrings.resetPasswordAction,
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.forgotPasswordTitle),
        leading: IconButton(
          tooltip: AppStrings.login,
          icon: const Icon(AppAssets.backIcon),
          onPressed: controller.busy
              ? null
              : () => GoRouter.maybeOf(context)?.go(AppRoutes.login),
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
                            AppStrings.forgotPasswordTitle,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: AppSizes.small),
                          Text(subtitle),
                          const SizedBox(height: AppSizes.medium),
                          if (controller.step == ForgotPasswordStep.email)
                            TextFormField(
                              controller: _email,
                              enabled: !controller.busy,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              decoration: const InputDecoration(
                                labelText: AppStrings.email,
                                prefixIcon: Icon(AppAssets.emailIcon),
                              ),
                              validator: ValidationUtils.email,
                            ),
                          if (controller.step == ForgotPasswordStep.otp) ...[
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
                            const SizedBox(height: AppSizes.small),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton(
                                  onPressed: controller.busy
                                      ? null
                                      : () {
                                          _otp.clear();
                                          controller.backToEmail();
                                        },
                                  child: const Text(AppStrings.email),
                                ),
                                TextButton(
                                  onPressed: controller.busy ||
                                          controller.resendSeconds > 0
                                      ? null
                                      : () async {
                                          final sent =
                                              await controller.resendOtp();
                                          if (mounted && sent) _otp.clear();
                                        },
                                  child: Text(controller.resendSeconds > 0
                                      ? AppStrings.resendOtpIn(
                                          controller.resendSeconds)
                                      : AppStrings.resendOtp),
                                ),
                              ],
                            ),
                          ],
                          if (controller.step ==
                              ForgotPasswordStep.newPassword) ...[
                            TextFormField(
                              controller: _newPassword,
                              enabled: !controller.busy,
                              obscureText: _obscureNew,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: AppStrings.newPassword,
                                helperText: AppStrings.passwordRulesHint,
                                helperMaxLines: 2,
                                prefixIcon: const Icon(AppAssets.passwordIcon),
                                suffixIcon: Focus(
                                  canRequestFocus: false,
                                  descendantsAreFocusable: false,
                                  child: IconButton(
                                    tooltip: AppStrings.togglePassword,
                                    onPressed: () => setState(
                                        () => _obscureNew = !_obscureNew),
                                    icon: Icon(_obscureNew
                                        ? AppAssets.showPasswordIcon
                                        : AppAssets.hidePasswordIcon),
                                  ),
                                ),
                              ),
                              validator: ValidationUtils.strongPassword,
                            ),
                            const SizedBox(height: AppSizes.gap),
                            TextFormField(
                              controller: _confirm,
                              enabled: !controller.busy,
                              obscureText: _obscureConfirm,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              decoration: InputDecoration(
                                labelText: AppStrings.confirmNewPassword,
                                prefixIcon: const Icon(AppAssets.passwordIcon),
                                suffixIcon: Focus(
                                  canRequestFocus: false,
                                  descendantsAreFocusable: false,
                                  child: IconButton(
                                    tooltip: AppStrings.togglePassword,
                                    onPressed: () => setState(() =>
                                        _obscureConfirm = !_obscureConfirm),
                                    icon: Icon(_obscureConfirm
                                        ? AppAssets.showPasswordIcon
                                        : AppAssets.hidePasswordIcon),
                                  ),
                                ),
                              ),
                              validator: (value) =>
                                  ValidationUtils.confirmPassword(
                                      value, _newPassword.text),
                            ),
                          ],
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
                          if (controller.step ==
                                  ForgotPasswordStep.newPassword &&
                              controller.error == AppStrings.resetTokenRejected)
                            TextButton(
                              onPressed: controller.busy
                                  ? null
                                  : () {
                                      _otp.clear();
                                      _newPassword.clear();
                                      _confirm.clear();
                                      controller.backToEmail();
                                    },
                              child: const Text(AppStrings.sendResetOtp),
                            ),
                          const SizedBox(height: AppSizes.page),
                          AppButton(
                            label: actionLabel,
                            busy: controller.busy,
                            onPressed: _submit,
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
