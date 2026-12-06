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
    final value = await showDialog<String>(
      context: context,
      builder: (_) => const _GoogleLinkDialog(),
    );
    if (!context.mounted || value == null) {
      auth.cancelGoogleLink();
      return;
    }
    await auth.linkGoogle(value);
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
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                        labelText: AppStrings.email,
                        prefixIcon: Icon(AppAssets.emailIcon)),
                    validator: ValidationUtils.email),
                const SizedBox(height: AppSizes.gap),
                _PasswordField(
                  controller: _password,
                  enabled: !auth.busy,
                  onSubmitted: _submit,
                ),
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
                if (auth.loginNeedsVerification)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: auth.busy
                          ? null
                          : () => GoRouter.maybeOf(context)?.push(
                                AppRoutes.verifyEmailFor(
                                  _email.text.trim().toLowerCase(),
                                ),
                              ),
                      child: const Text(AppStrings.verifyEmailAction),
                    ),
                  ),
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

class _GoogleLinkDialog extends StatefulWidget {
  const _GoogleLinkDialog();

  @override
  State<_GoogleLinkDialog> createState() => _GoogleLinkDialogState();
}

class _GoogleLinkDialogState extends State<_GoogleLinkDialog> {
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _confirm() {
    if (_password.text.isNotEmpty) {
      Navigator.pop(context, _password.text);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text(AppStrings.googleLinkAction),
        content: TextField(
          controller: _password,
          obscureText: _obscure,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _confirm(),
          decoration: InputDecoration(
            labelText: AppStrings.googleLinkPassword,
            suffixIcon: Focus(
              canRequestFocus: false,
              descendantsAreFocusable: false,
              child: IconButton(
                tooltip: AppStrings.togglePassword,
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? AppAssets.showPasswordIcon
                      : AppAssets.hidePasswordIcon,
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: _confirm,
            child: const Text(AppStrings.googleLinkAction),
          ),
        ],
      );
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.controller,
    required this.enabled,
    required this.onSubmitted,
  });
  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSubmitted;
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
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => widget.onSubmitted(),
        autofillHints: const [AutofillHints.password],
        decoration: InputDecoration(
            labelText: AppStrings.password,
            prefixIcon: const Icon(AppAssets.passwordIcon),
            suffixIcon: Focus(
              canRequestFocus: false,
              descendantsAreFocusable: false,
              child: IconButton(
                  tooltip: AppStrings.togglePassword,
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(_obscure
                      ? AppAssets.showPasswordIcon
                      : AppAssets.hidePasswordIcon)),
            )),
        validator: ValidationUtils.password,
      );
}
