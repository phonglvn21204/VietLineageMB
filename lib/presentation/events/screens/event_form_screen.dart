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
  bool? _validationMode;
  bool _confirming = false;
  final _nameFocus = FocusNode();
  final _fieldKeys = {
    for (final field in EventFormField.values) field: GlobalKey(),
  };

  Map<EventFormField, String> get _errors => _validationMode == null
      ? const {}
      : controller.validationErrors(_validationMode!);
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
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _submit(bool publishing) async {
    if (controller.versionConflict || controller.busy || _confirming) return;
    setState(() => _validationMode = publishing);
    final errors = _errors;
    if (errors.isNotEmpty) {
      final first = EventFormField.values.firstWhere(errors.containsKey);
      if (first == EventFormField.name) {
        _nameFocus.requestFocus();
      } else {
        FocusScope.of(context).unfocus();
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final target = _fieldKeys[first]?.currentContext;
        if (target != null) {
          Scrollable.ensureVisible(target, alignment: 0.15);
        }
      });
      return;
    }
    FocusScope.of(context).unfocus();
    if (publishing || controller.reviewRequired) {
      setState(() => _confirming = true);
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
      if (!mounted) return;
      setState(() => _confirming = false);
      if (confirm != true) return;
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSection(
                title: AppStrings.eventBasics,
                children: [
                  TextField(
                    key: _fieldKeys[EventFormField.name],
                    controller: _name,
                    focusNode: _nameFocus,
                    enabled: !controller.busy,
                    maxLength: 255,
                    decoration: InputDecoration(
                      labelText: AppStrings.eventName,
                      errorText: _errors[EventFormField.name],
                      errorMaxLines: 8,
                    ),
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
                    controller: controller,
                    showPlace: false,
                    memberKey: _fieldKeys[EventFormField.member],
                    memberError: _errors[EventFormField.member],
                  ),
                ],
              ),
              AppSection(
                title: AppStrings.eventTimePlace,
                children: [
                  const Text(AppStrings.vietnamTime),
                  EventDateField(
                      key: _fieldKeys[EventFormField.start],
                      error: _errors[EventFormField.start],
                      label: AppStrings.start,
                      value: controller.start,
                      enabled: !controller.busy,
                      onChanged: (date) =>
                          controller.setDate(date, isEnd: false)),
                  EventDateField(
                      key: _fieldKeys[EventFormField.end],
                      error: _errors[EventFormField.end],
                      label: AppStrings.end,
                      value: controller.end,
                      enabled: !controller.busy,
                      onChanged: (date) =>
                          controller.setDate(date, isEnd: true)),
                  EventReferenceFields(
                    controller: controller,
                    showPeople: false,
                    placeKey: _fieldKeys[EventFormField.place],
                    placeError: _errors[EventFormField.place],
                  ),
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
              if (controller.error != null &&
                  !_errors.containsValue(controller.error))
                Text(controller.error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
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
                  onPressed: controller.busy ||
                          controller.versionConflict ||
                          _confirming
                      ? null
                      : () => _submit(false),
                  child: Text(controller.busy
                      ? AppStrings.loading
                      : controller.original?.status == 'PUBLISHED'
                          ? AppStrings.saveEvent
                          : AppStrings.saveDraft)),
              if (controller.original?.status != 'PUBLISHED')
                FilledButton(
                    onPressed: controller.busy ||
                            controller.versionConflict ||
                            _confirming
                        ? null
                        : () => _submit(true),
                    child: Text(controller.busy
                        ? AppStrings.loading
                        : AppStrings.publish)),
            ],
          ),
        ),
      );
}
