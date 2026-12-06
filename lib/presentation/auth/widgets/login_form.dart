import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_routes.dart';
import '../../../application/auth/auth_controller.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/validation_utils.dart';
import '../../../shared_ui/widgets/app_button.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});
  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    context.read<AuthController>().login(_email.text, _password.text);
  }

  Future<void> _showGoogleLink(
      BuildContext context, AuthController auth) async {
    final password = TextEditingController();
    try {
      final value = await showDialog<String>(
          context: context,
          builder: (dialogContext) => AlertDialog(
                title: const Text(AppStrings.googleLinkAction),
                content: TextField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: AppStrings.googleLinkPassword),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text(AppStrings.cancel),
                  ),
                  FilledButton(
                    onPressed: () {
                      if (password.text.isNotEmpty) {
                        Navigator.pop(dialogContext, password.text);
                      }
                    },
                    child: const Text(AppStrings.googleLinkAction),
                  ),
                ],
              ));
      if (!context.mounted || value == null) {
        auth.cancelGoogleLink();
        return;
      }
      await auth.linkGoogle(value);
    } finally {
      password.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return AutofillGroup(
        child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppStrings.welcomeBack,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                ),
                const SizedBox(height: AppSizes.small),
                const Text(AppStrings.loginIntro, textAlign: TextAlign.center),
                const SizedBox(height: AppSizes.medium),
                TextFormField(
                    controller: _email,
                    enabled: !auth.busy,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                        labelText: AppStrings.email,
                        prefixIcon: Icon(AppAssets.emailIcon)),
                    validator: ValidationUtils.email),
                const SizedBox(height: AppSizes.gap),
                _PasswordField(controller: _password, enabled: !auth.busy),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: auth.busy
                        ? null
                        : () => GoRouter.maybeOf(context)
                            ?.push(AppRoutes.forgotPassword),
                    child: const Text(AppStrings.forgotPassword),
                  ),
                ),
                if (auth.error != null)
                  Padding(
                      padding: const EdgeInsets.only(top: AppSizes.gap),
                      child: Text(auth.error!,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error))),
                if (auth.logoutWarning != null) Text(auth.logoutWarning!),
                const SizedBox(height: AppSizes.medium),
                AppButton(
                    label: AppStrings.login,
                    busy: auth.busy,
                    onPressed: _submit),
                const SizedBox(height: AppSizes.small),
                OutlinedButton(
                  onPressed: auth.busy
                      ? null
                      : () async {
                          if (!auth.googleAvailable) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(AppStrings.googleLoginNotice)),
                            );
                            return;
                          }
                          await auth.loginGoogle();
                          if (!context.mounted || !auth.googleLinkPending) {
                            return;
                          }
                          await _showGoogleLink(context, auth);
                        },
                  child: const Text(AppStrings.googleLoginLabel),
                ),
                const SizedBox(height: AppSizes.small),
                TextButton(
                  onPressed: auth.busy
                      ? null
                      : () =>
                          GoRouter.maybeOf(context)?.push(AppRoutes.register),
                  child: const Text(AppStrings.noAccountPrompt),
                ),
              ],
            )));
  }
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({required this.controller, required this.enabled});
  final TextEditingController controller;
  final bool enabled;
  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;
  @override
  Widget build(BuildContext context) => TextFormField(
        controller: widget.controller,
        enabled: widget.enabled,
        obscureText: _obscure,
        autofillHints: const [AutofillHints.password],
        decoration: InputDecoration(
            labelText: AppStrings.password,
            prefixIcon: const Icon(AppAssets.passwordIcon),
            suffixIcon: IconButton(
                tooltip: AppStrings.togglePassword,
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(_obscure
                    ? AppAssets.showPasswordIcon
                    : AppAssets.hidePasswordIcon))),
        validator: ValidationUtils.password,
      );
}
