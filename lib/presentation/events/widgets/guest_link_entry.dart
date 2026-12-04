import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_routes.dart';
import '../../../domain/models/guest_event.dart';
import '../../../shared_ui/constants/app_strings.dart';

class GuestLinkEntry extends StatelessWidget {
  const GuestLinkEntry({super.key});
  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () async {
      final slug = await showDialog<String>(context: context, builder: (_) => const _LinkDialog());
      if (slug != null && context.mounted) {
        context.push(AppRoutes.guestEvents(slug));
      }
    }, child: const Text(AppStrings.openGuestLink),
  );
}

class _LinkDialog extends StatefulWidget {
  const _LinkDialog();
  @override
  State<_LinkDialog> createState() => _LinkDialogState();
}
class _LinkDialogState extends State<_LinkDialog> {
  final _link = TextEditingController();
  bool _invalid = false;
  @override
  void dispose() { _link.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text(AppStrings.openGuestLink),
    content: TextField(controller: _link,
      decoration: InputDecoration(labelText: AppStrings.guestLink,
        errorText: _invalid ? AppStrings.invalidGuestLink : null)),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text(AppStrings.cancel)),
      FilledButton(onPressed: () {
        final slug = GuestWebsiteSlug.fromLink(_link.text);
        if (slug == null) { setState(() => _invalid = true); return; }
        Navigator.pop(context, slug);
      }, child: const Text(AppStrings.confirm)),
    ],
  );
}
