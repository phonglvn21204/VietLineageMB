import 'package:flutter/material.dart';
import '../../../application/events/event_detail_controller.dart';
import '../../../domain/models/event_reminder.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';

class ReminderCard extends StatelessWidget {
  const ReminderCard({super.key, required this.controller});
  final EventDetailController controller;

  Future<void> _edit(BuildContext context, EventReminder? rule) async {
    final result = await showDialog<_RuleDraft>(context: context,
      builder: (_) => _RuleForm(rule: rule, eventName: controller.event!.name));
    if (result == null || !context.mounted || !controller.active) return;
    await controller.saveReminder(result.name, result.minutes, result.enabled, rule);
  }

  @override
  Widget build(BuildContext context) {
    final closed = controller.event?.status == 'CANCELLED';
    return Card(child: Padding(padding: const EdgeInsets.all(AppSizes.medium),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(AppStrings.reminders, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSizes.small),
        const Text(AppStrings.reminderNote),
        if (controller.owner == true) ...[
          if (controller.reminderError != null)
            ErrorRetryView(message: controller.reminderError!, onRetry: controller.open)
          else if (controller.reminders.isEmpty)
            const EmptyState(message: AppStrings.noReminders),
          for (final rule in controller.reminders)
            ListTile(contentPadding: EdgeInsets.zero,
              leading: Icon(rule.enabled ? Icons.notifications_active_outlined : Icons.notifications_off_outlined),
              title: Text(rule.name),
              subtitle: Text('${AppStrings.leadTime(rule.minutes)} · ${rule.enabled ? AppStrings.enabled : AppStrings.disabled}'),
              trailing: closed ? null : IconButton(tooltip: AppStrings.editReminder,
                onPressed: controller.busy ? null : () => _edit(context, rule), icon: const Icon(Icons.edit_outlined))),
          if (!closed && controller.reminderError == null)
            OutlinedButton.icon(onPressed: controller.busy ? null : () => _edit(context, null),
              icon: const Icon(Icons.add), label: const Text(AppStrings.addReminder)),
        ],
      ]),
    ));
  }
}

class _RuleDraft {
  const _RuleDraft(this.name, this.minutes, this.enabled);
  final String name;
  final int minutes;
  final bool enabled;
}

class _RuleForm extends StatefulWidget {
  const _RuleForm({required this.rule, required this.eventName});
  final EventReminder? rule;
  final String eventName;
  @override
  State<_RuleForm> createState() => _RuleFormState();
}

class _RuleFormState extends State<_RuleForm> {
  late final TextEditingController _name, _minutes;
  late bool _enabled;
  String? _error;
  static const _presets = [0, 60, 180, 720, 1440, 4320, 10080, 43200];
  @override
  void initState() {
    super.initState();
    final defaultName = AppStrings.reminderDefault(widget.eventName);
    _name = TextEditingController(text: widget.rule?.name ??
      (defaultName.length > 255 ? defaultName.substring(0, 255) : defaultName));
    _minutes = TextEditingController(text: (widget.rule?.minutes ?? 1440).toString());
    _enabled = widget.rule?.enabled ?? true;
  }
  @override
  void dispose() { _name.dispose(); _minutes.dispose(); super.dispose(); }

  void _save() {
    final minutes = int.tryParse(_minutes.text.trim());
    final name = _name.text.trim();
    if (minutes == null || minutes < 0 || minutes > 43200 || name.isEmpty || name.length > 255) {
      setState(() => _error = AppStrings.reminderInvalid); return;
    }
    Navigator.pop(context, _RuleDraft(name, minutes, _enabled));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.rule == null ? AppStrings.addReminder : AppStrings.editReminder),
    content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: _name, maxLength: 255,
        decoration: const InputDecoration(labelText: AppStrings.reminderName)),
      TextField(controller: _minutes, keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: AppStrings.reminderMinutes)),
      Wrap(spacing: AppSizes.small, children: [
        for (final value in _presets)
          ActionChip(label: Text(AppStrings.leadTime(value)),
            onPressed: () => setState(() => _minutes.text = value.toString())),
      ]),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text(AppStrings.enabled),
        value: _enabled, onChanged: (value) => setState(() => _enabled = value)),
      if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
    ])),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text(AppStrings.cancel)),
      FilledButton(onPressed: _save, child: const Text(AppStrings.saveReminder)),
    ],
  );
}
