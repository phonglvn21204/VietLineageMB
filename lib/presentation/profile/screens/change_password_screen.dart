import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_routes.dart';
import '../../../application/account/profile_controller.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/validation_utils.dart';
import '../../../shared_ui/widgets/app_button.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNext = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_form.currentState?.validate() != true) {
      return;
    }
    FocusScope.of(context).unfocus();
    final ok = await context.read<ProfileController>().changePassword(
          currentPassword: _current.text,
          newPassword: _next.text,
        );
    if (!mounted || !ok) {
      return;
    }
    GoRouter.maybeOf(context)?.go(AppRoutes.loginWithNotice('password'));
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ProfileController>();
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.changePasswordTitle)),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.page),
            child: Center(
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
                          const Text(AppStrings.changePasswordNotice),
                          const SizedBox(height: AppSizes.medium),
                          TextFormField(
                            controller: _current,
                            enabled: !controller.busy,
                            obscureText: _obscureCurrent,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: AppStrings.currentPassword,
                              prefixIcon: const Icon(AppAssets.passwordIcon),
                              suffixIcon: Focus(
                                canRequestFocus: false,
                                descendantsAreFocusable: false,
                                child: IconButton(
                                  tooltip: AppStrings.togglePassword,
                                  onPressed: () => setState(
                                      () => _obscureCurrent = !_obscureCurrent),
                                  icon: Icon(_obscureCurrent
                                      ? AppAssets.showPasswordIcon
                                      : AppAssets.hidePasswordIcon),
                                ),
                              ),
                            ),
                            validator: ValidationUtils.password,
                          ),
                          const SizedBox(height: AppSizes.gap),
                          TextFormField(
                            controller: _next,
                            enabled: !controller.busy,
                            obscureText: _obscureNext,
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
                                      () => _obscureNext = !_obscureNext),
                                  icon: Icon(_obscureNext
                                      ? AppAssets.showPasswordIcon
                                      : AppAssets.hidePasswordIcon),
                                ),
                              ),
                            ),
                            validator: (value) {
                              final base =
                                  ValidationUtils.strongPassword(value);
                              if (base != null) {
                                return base;
                              }
                              if (value == _current.text) {
                                return AppStrings.passwordSameAsCurrent;
                              }
                              return null;
                            },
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
                                  onPressed: () => setState(
                                      () => _obscureConfirm = !_obscureConfirm),
                                  icon: Icon(_obscureConfirm
                                      ? AppAssets.showPasswordIcon
                                      : AppAssets.hidePasswordIcon),
                                ),
                              ),
                            ),
                            validator: (value) =>
                                ValidationUtils.confirmPassword(
                                    value, _next.text),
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
                            label: AppStrings.changePasswordTitle,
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
