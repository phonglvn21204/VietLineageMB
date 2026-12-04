import 'package:flutter/material.dart';
import '../../../application/events/events_controller.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class EventFilters extends StatelessWidget {
  const EventFilters({super.key, required this.controller});
  final EventsController controller;
  static const types = ['MEMORIAL', 'CLAN_MEETING', 'CLAN_ACTIVITY', 'OTHER'];
  static const statuses = ['DRAFT', 'PUBLISHED', 'CANCELLED'];

  @override
  Widget build(BuildContext context) => Column(children: [
    DropdownButtonFormField<String>(
      value: controller.type ?? '',
      isExpanded: true,
      decoration: const InputDecoration(labelText: AppStrings.eventTypeLabel),
      items: [
        const DropdownMenuItem(value: '', child: Text(AppStrings.all)),
        for (final type in types)
          DropdownMenuItem(value: type, child: Text(AppStrings.eventType(type))),
      ],
      onChanged: controller.busy ? null : (value) => controller.filters(
        nextType: value == '' ? null : value, nextStatus: controller.status),
    ),
    const SizedBox(height: AppSizes.small),
    DropdownButtonFormField<String>(
      value: controller.status ?? '',
      isExpanded: true,
      decoration: const InputDecoration(labelText: AppStrings.eventStatusLabel),
      items: [
        const DropdownMenuItem(value: '', child: Text(AppStrings.all)),
        for (final status in statuses)
          DropdownMenuItem(value: status, child: Text(AppStrings.eventStatus(status))),
      ],
      onChanged: controller.busy ? null : (value) => controller.filters(
        nextType: controller.type, nextStatus: value == '' ? null : value),
    ),
  ]);
}
