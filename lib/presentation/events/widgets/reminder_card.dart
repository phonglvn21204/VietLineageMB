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
    await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _RuleForm(
            rule: rule,
            eventName: controller.event!.name,
            controller: controller));
  }

  @override
  Widget build(BuildContext context) {
    final closed = controller.event?.status == 'CANCELLED';
    return Card(
        child: Padding(
      padding: const EdgeInsets.all(AppSizes.medium),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(AppStrings.reminders,
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSizes.small),
        const Text(AppStrings.reminderNote),
        if (controller.owner == true) ...[
          if (controller.reminderError != null)
            ErrorRetryView(
                message: controller.reminderError!, onRetry: controller.open)
          else if (controller.reminders.isEmpty)
            const EmptyState(message: AppStrings.noReminders),
          for (final rule in controller.reminders)
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(rule.enabled
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_off_outlined),
                title: Text(rule.name),
                subtitle: Text(
                    '${AppStrings.leadTime(rule.minutes)} · ${rule.enabled ? AppStrings.enabled : AppStrings.disabled}'),
                trailing: closed
                    ? null
                    : IconButton(
                        tooltip: AppStrings.editReminder,
                        onPressed:
                            controller.busy ? null : () => _edit(context, rule),
                        icon: const Icon(Icons.edit_outlined))),
          if (!closed && controller.reminderError == null)
            OutlinedButton.icon(
                onPressed: controller.busy ? null : () => _edit(context, null),
                icon: const Icon(Icons.add),
                label: const Text(AppStrings.addReminder)),
        ],
      ]),
    ));
  }
}

class _RuleForm extends StatefulWidget {
  const _RuleForm(
      {required this.rule, required this.eventName, required this.controller});
  final EventReminder? rule;
  final String eventName;
  final EventDetailController controller;
  @override
  State<_RuleForm> createState() => _RuleFormState();
}

class _RuleFormState extends State<_RuleForm> {
  late final TextEditingController _name, _minutes;
  late bool _enabled;
  String? _error;
  bool _busy = false;
  static const _presets = [0, 60, 180, 720, 1440, 4320, 10080, 43200];
  @override
  void initState() {
    super.initState();
    final defaultName = AppStrings.reminderDefault(widget.eventName);
    _name = TextEditingController(
        text: widget.rule?.name ??
            (defaultName.length > 255
                ? defaultName.substring(0, 255)
                : defaultName));
    _minutes =
        TextEditingController(text: (widget.rule?.minutes ?? 1440).toString());
    _enabled = widget.rule?.enabled ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !widget.controller.active) return;
    final minutes = int.tryParse(_minutes.text.trim());
    final name = _name.text.trim();
    if (minutes == null ||
        minutes < 0 ||
        minutes > 43200 ||
        name.isEmpty ||
        name.length > 255) {
      setState(() => _error = AppStrings.reminderInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final saved = await widget.controller
        .saveReminder(name, minutes, _enabled, widget.rule);
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _busy = false;
        _error = widget.controller.error ?? AppStrings.rejected;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(widget.rule == null
            ? AppStrings.addReminder
            : AppStrings.editReminder),
        content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: _name,
              enabled: !_busy,
              maxLength: 255,
              decoration:
                  const InputDecoration(labelText: AppStrings.reminderName)),
          TextField(
              controller: _minutes,
              enabled: !_busy,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: AppStrings.reminderMinutes)),
          Wrap(spacing: AppSizes.small, children: [
            for (final value in _presets)
              ActionChip(
                  label: Text(AppStrings.leadTime(value)),
                  onPressed: _busy
                      ? null
                      : () => setState(() => _minutes.text = value.toString())),
          ]),
          SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(AppStrings.enabled),
              value: _enabled,
              onChanged:
                  _busy ? null : (value) => setState(() => _enabled = value)),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null)
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ])),
        actions: [
          TextButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
              child: const Text(AppStrings.cancel)),
          FilledButton(
              onPressed: _busy ? null : _save,
              child: const Text(AppStrings.saveReminder)),
        ],
      ));
}
