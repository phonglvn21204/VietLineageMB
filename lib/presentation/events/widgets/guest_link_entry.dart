import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_routes.dart';
import '../../../domain/models/guest_event.dart';
import '../../../shared_ui/constants/app_strings.dart';

class GuestLinkEntry extends StatelessWidget {
  const GuestLinkEntry({super.key, this.replace = false});
  final bool replace;
  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: () async {
          final invitation = await showDialog<GuestInvitation>(
              context: context, builder: (_) => const _LinkDialog());
          if (invitation != null && context.mounted) {
            if (replace) {
              context.pushReplacement(AppRoutes.guestEvents(invitation.slug),
                  extra: invitation);
            } else {
              context.push(AppRoutes.guestEvents(invitation.slug),
                  extra: invitation);
            }
          }
        },
        child: const Text(AppStrings.openGuestLink),
      );
}

class _LinkDialog extends StatefulWidget {
  const _LinkDialog();
  @override
  State<_LinkDialog> createState() => _LinkDialogState();
}

class _LinkDialogState extends State<_LinkDialog> {
  final _link = TextEditingController();
  final _code = TextEditingController();
  bool _invalid = false;
  @override
  void dispose() {
    _link.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text(AppStrings.openGuestLink),
        content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: _link,
              minLines: 2,
              maxLines: 5,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                  labelText: AppStrings.guestInvitation,
                  errorText:
                      _invalid ? AppStrings.invalidGuestInvitation : null)),
          TextField(
              controller: _code,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                  labelText: AppStrings.optionalGuestCode)),
        ])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(AppStrings.cancel)),
          FilledButton(
              onPressed: () {
                final invitation =
                    GuestInvitation.parse(_link.text, separateCode: _code.text);
                if (invitation == null) {
                  setState(() => _invalid = true);
                  return;
                }
                _link.clear();
                _code.clear();
                Navigator.pop(context, invitation);
              },
              child: const Text(AppStrings.confirm)),
        ],
      );
}
