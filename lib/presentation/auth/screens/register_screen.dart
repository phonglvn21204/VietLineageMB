import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/app_routes.dart';
import '../../../application/auth/register_controller.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/validation_utils.dart';
import '../../../shared_ui/widgets/app_button.dart';
import '../widgets/brand_header.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_form.currentState?.validate() != true) {
      return;
    }
    FocusScope.of(context).unfocus();
    final controller = context.read<RegisterController>();
    final ok = await controller.register(
      fullName: _fullName.text,
      email: _email.text,
      password: _password.text,
      phone: _phone.text,
    );
    if (!mounted || !ok) {
      return;
    }
    context.go(AppRoutes.verifyEmailFor(controller.email));
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<RegisterController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.register),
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
              padding: const EdgeInsets.fromLTRB(
                AppSizes.large,
                AppSizes.medium,
                AppSizes.large,
                AppSizes.section,
              ),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: AppSizes.formMaxWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const BrandHeader(),
                    const SizedBox(height: AppSizes.medium),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSizes.medium),
                        child: AutofillGroup(
                          child: Form(
                            key: _form,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  AppStrings.register,
                                  style:
                                      Theme.of(context).textTheme.headlineSmall,
                                ),
                                const SizedBox(height: AppSizes.small),
                                const Text(AppStrings.registerSubtitle),
                                const SizedBox(height: AppSizes.medium),
                                TextFormField(
                                  controller: _fullName,
                                  enabled: !controller.busy,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.name],
                                  decoration: const InputDecoration(
                                    labelText: AppStrings.fullName,
                                    prefixIcon: Icon(AppAssets.profileIcon),
                                  ),
                                  validator: ValidationUtils.fullName,
                                ),
                                const SizedBox(height: AppSizes.gap),
                                TextFormField(
                                  controller: _email,
                                  enabled: !controller.busy,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.email],
                                  decoration: const InputDecoration(
                                    labelText: AppStrings.email,
                                    prefixIcon: Icon(AppAssets.emailIcon),
                                  ),
                                  validator: ValidationUtils.email,
                                ),
                                const SizedBox(height: AppSizes.gap),
                                TextFormField(
                                  controller: _phone,
                                  enabled: !controller.busy,
                                  keyboardType: TextInputType.phone,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [
                                    AutofillHints.telephoneNumber
                                  ],
                                  decoration: const InputDecoration(
                                    labelText: AppStrings.phoneOptional,
                                    prefixIcon: Icon(AppAssets.phoneIcon),
                                  ),
                                  validator: ValidationUtils.optionalPhone,
                                ),
                                const SizedBox(height: AppSizes.gap),
                                TextFormField(
                                  controller: _password,
                                  enabled: !controller.busy,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [
                                    AutofillHints.newPassword
                                  ],
                                  decoration: InputDecoration(
                                    labelText: AppStrings.password,
                                    helperText: AppStrings.passwordRulesHint,
                                    helperMaxLines: 2,
                                    prefixIcon:
                                        const Icon(AppAssets.passwordIcon),
                                    suffixIcon: Focus(
                                      canRequestFocus: false,
                                      descendantsAreFocusable: false,
                                      child: IconButton(
                                        tooltip: AppStrings.togglePassword,
                                        onPressed: () => setState(() =>
                                            _obscurePassword =
                                                !_obscurePassword),
                                        icon: Icon(_obscurePassword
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
                                    labelText: AppStrings.confirmPassword,
                                    prefixIcon:
                                        const Icon(AppAssets.passwordIcon),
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
                                          value, _password.text),
                                ),
                                if (controller.error != null)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                        top: AppSizes.gap),
                                    child: Text(
                                      controller.error!,
                                      style: TextStyle(
                                        color:
                                            Theme.of(context).colorScheme.error,
                                      ),
                                    ),
                                  ),
                                if (controller.error ==
                                    AppStrings.registerConflict)
                                  Wrap(
                                    spacing: AppSizes.small,
                                    children: [
                                      TextButton(
                                        onPressed: controller.busy
                                            ? null
                                            : () => context.go(
                                                AppRoutes.verifyEmailFor(_email
                                                    .text
                                                    .trim()
                                                    .toLowerCase())),
                                        child: const Text(
                                            AppStrings.verifyEmailTitle),
                                      ),
                                      TextButton(
                                        onPressed: controller.busy
                                            ? null
                                            : () => context
                                                .go(AppRoutes.forgotPassword),
                                        child: const Text(
                                            AppStrings.forgotPassword),
                                      ),
                                    ],
                                  ),
                                const SizedBox(height: AppSizes.page),
                                AppButton(
                                  label: AppStrings.registerAction,
                                  busy: controller.busy,
                                  onPressed: _submit,
                                ),
                                const SizedBox(height: AppSizes.small),
                                TextButton(
                                  onPressed: controller.busy
                                      ? null
                                      : () => context.go(AppRoutes.login),
                                  child:
                                      const Text(AppStrings.hasAccountPrompt),
                                ),
                              ],
                            ),
                          ),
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
    );
  }
}
