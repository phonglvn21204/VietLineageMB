import 'package:flutter/material.dart';
import '../../../shared_ui/widgets/app_dropdown.dart';
import '../../../shared_ui/widgets/app_section.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../application/events/event_form_controller.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../widgets/event_date_field.dart';
import '../widgets/event_filters.dart';
import '../widgets/event_reference_fields.dart';

class EventFormScreen extends StatelessWidget {
  const EventFormScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final controller = context.watch<EventFormController>();
    return Scaffold(
      appBar: AppBar(
          title: Text(controller.eventId == null
              ? AppStrings.newEvent
              : AppStrings.editEvent)),
      body: SafeArea(
          child: controller.ready
              ? _EventForm(controller: controller)
              : controller.busy
                  ? const LoadingView()
                  : Center(
                      child: ErrorRetryView(
                          message: controller.error ?? AppStrings.forbidden,
                          onRetry: controller.open))),
    );
  }
}

class _EventForm extends StatefulWidget {
  const _EventForm({required this.controller});
  final EventFormController controller;
  @override
  State<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<_EventForm> {
  late final TextEditingController _name, _description;
  bool _allowPop = false;
  EventFormController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: controller.name);
    _description = TextEditingController(text: controller.description);
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit(bool publishing) async {
    FocusScope.of(context).unfocus();
    if (controller.versionConflict || controller.busy) return;
    if (publishing || controller.reviewRequired) {
      final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
                title: Text(
                    publishing ? AppStrings.publish : AppStrings.saveEvent),
                content: Text(controller.reviewRequired
                    ? AppStrings.confirmRebased
                    : AppStrings.publishConfirm),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text(AppStrings.cancel)),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(publishing
                          ? AppStrings.publish
                          : AppStrings.saveEvent)),
                ],
              ));
      if (confirm != true || !mounted) return;
    }
    final result =
        await controller.submit(publishing: publishing, confirmedReview: true);
    if (!mounted || result == null) return;
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.pop(result.id);
    });
  }

  Future<void> _discard() async {
    if (controller.busy) return;
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text(AppStrings.discardTitle),
              content: const Text(AppStrings.discardBody),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text(AppStrings.keepEditing)),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text(AppStrings.discard)),
              ],
            ));
    if (!mounted || confirmed != true) return;
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.pop(controller.original?.id);
    });
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
        canPop: _allowPop || (!controller.dirty && !controller.busy),
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _discard();
        },
        child:
            ListView(padding: const EdgeInsets.all(AppSizes.medium), children: [
          AppSection(
            title: AppStrings.eventBasics,
            children: [
              TextField(
                controller: _name,
                enabled: !controller.busy,
                maxLength: 255,
                decoration:
                    const InputDecoration(labelText: AppStrings.eventName),
                onChanged: (value) => controller.edit(nextName: value),
              ),
              AppDropdown<String>(
                value: controller.type,
                isExpanded: true,
                decoration: const InputDecoration(
                    labelText: AppStrings.eventTypeLabel),
                items: [
                  for (final type in EventFilters.types)
                    DropdownMenuItem(
                      value: type,
                      child: Text(AppStrings.eventType(type)),
                    ),
                ],
                onChanged: controller.busy
                    ? null
                    : (value) => controller.edit(nextType: value),
              ),
            ],
          ),
          AppSection(
            title: AppStrings.eventPeople,
            children: [
              EventReferenceFields(
                  controller: controller, showPlace: false),
            ],
          ),
          AppSection(
            title: AppStrings.eventTimePlace,
            children: [
              const Text(AppStrings.vietnamTime),
              EventDateField(
                  label: AppStrings.start,
                  value: controller.start,
                  enabled: !controller.busy,
                  onChanged: (date) =>
                      controller.setDate(date, isEnd: false)),
              EventDateField(
                  label: AppStrings.end,
                  value: controller.end,
                  enabled: !controller.busy,
                  onChanged: (date) =>
                      controller.setDate(date, isEnd: true)),
              EventReferenceFields(
                  controller: controller, showPeople: false),
            ],
          ),
          AppSection(
            title: AppStrings.eventNotes,
            children: [
              TextField(
                controller: _description,
                enabled: !controller.busy,
                maxLength: 5000,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                    labelText: AppStrings.eventDescription),
                onChanged: (value) =>
                    controller.edit(nextDescription: value),
              ),
            ],
          ),
          if (controller.error != null)
            Text(controller.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          if (controller.versionConflict)
            OutlinedButton(
                onPressed: controller.busy
                    ? null
                    : () async {
                        await controller.reloadLatest();
                        if (!mounted) return;
                        _name.text = controller.name;
                        _description.text = controller.description;
                      },
                child: const Text(AppStrings.reloadVersion)),
          if (controller.busy) const LoadingView(),
          OutlinedButton(
              onPressed: controller.busy || controller.versionConflict
                  ? null
                  : () => _submit(false),
              child: Text(controller.original?.status == 'PUBLISHED'
                  ? AppStrings.saveEvent
                  : AppStrings.saveDraft)),
          if (controller.original?.status != 'PUBLISHED')
            FilledButton(
                onPressed: controller.busy || controller.versionConflict
                    ? null
                    : () => _submit(true),
                child: const Text(AppStrings.publish)),
        ]),
      );
}
