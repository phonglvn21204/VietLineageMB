import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/auth/auth_controller.dart';
import '../../../shared_ui/constants/app_strings.dart';

/// Asks before signing out: both logout buttons sit where a stray tap is easy.
Future<void> confirmLogout(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text(AppStrings.logoutConfirmTitle),
      content: const Text(AppStrings.logoutConfirmBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text(AppStrings.logout),
        ),
      ],
    ),
  );
  if (confirmed == true && context.mounted) {
    await context.read<AuthController>().logout();
  }
}
