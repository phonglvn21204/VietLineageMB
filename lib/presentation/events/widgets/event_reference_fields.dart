import 'package:flutter/material.dart';
import '../../../application/events/event_form_controller.dart';
import '../../../domain/models/event_options.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import 'event_option_picker.dart';
import 'place_form.dart';

class EventReferenceFields extends StatelessWidget {
  const EventReferenceFields({
    super.key,
    required this.controller,
    this.showPeople = true,
    this.showPlace = true,
  });
  final EventFormController controller;
  final bool showPeople, showPlace;

  Future<void> _member(BuildContext context) async {
    final option = await chooseEventOption<EventMember>(context,
        title: AppStrings.chooseMember,
        searchable: true,
        load: controller.members);
    if (option != null && context.mounted && controller.active) {
      controller.setMember(option);
    }
  }

  Future<void> _responsible(BuildContext context) async {
    final option = await chooseEventOption<EventOption>(context,
        title: AppStrings.chooseResponsible,
        load: (_, page) => controller.responsibles(page));
    if (option != null && context.mounted && controller.active) {
      controller.setResponsible(option);
    }
  }

  Future<void> _place(BuildContext context) async {
    final option = await chooseEventOption<EventPlace>(context,
        title: AppStrings.choosePlace,
        load: (_, page) => controller.places(page));
    if (option != null && context.mounted && controller.active) {
      controller.setPlace(option);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showPeople) ...[
            _ReferenceField(
                label: controller.type == 'MEMORIAL'
                    ? AppStrings.memorialMember
                    : AppStrings.memberLabel,
                value: controller.member,
                enabled: !controller.busy,
                onChoose: () => _member(context),
                onClear: () => controller.setMember(null)),
            if (controller.type == 'MEMORIAL' && controller.member != null) ...[
              TextButton(
                  onPressed:
                      controller.busy ? null : controller.loadAnniversary,
                  child: const Text(AppStrings.anniversaryPreview)),
              if (controller.preview != null)
                if (controller.preview!.dates.isEmpty)
                  const Text(AppStrings.anniversaryUnavailable)
                else
                  Wrap(spacing: AppSizes.small, children: [
                    for (final date in controller.preview!.dates)
                      ActionChip(
                          label: Text(date),
                          onPressed: controller.busy
                              ? null
                              : () => controller.chooseAnniversary(date)),
                  ]),
            ],
            _ReferenceField(
                label: AppStrings.responsibleLabel,
                value: controller.responsible,
                enabled: !controller.busy,
                onChoose: () => _responsible(context),
                onClear: () => controller.setResponsible(null)),
          ],
          if (showPlace) ...[
            _ReferenceField(
                label: AppStrings.locationLabel,
                value: controller.place,
                enabled: !controller.busy,
                onChoose: () => _place(context),
                onClear: () => controller.setPlace(null)),
            OutlinedButton.icon(
                onPressed: controller.busy
                    ? null
                    : () async {
                        await showPlaceForm(context, controller);
                      },
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text(AppStrings.newPlace)),
          ],
        ],
      );
}

class _ReferenceField extends StatelessWidget {
  const _ReferenceField(
      {required this.label,
      required this.value,
      required this.enabled,
      required this.onChoose,
      required this.onClear});
  final String label;
  final EventOption? value;
  final bool enabled;
  final VoidCallback onChoose, onClear;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        subtitle: Text(value?.name ?? AppStrings.noSelection),
        onTap: enabled ? onChoose : null,
        trailing: value == null
            ? const Icon(Icons.chevron_right)
            : IconButton(
                tooltip: AppStrings.clear,
                onPressed: enabled ? onClear : null,
                icon: const Icon(Icons.clear)),
      );
}
