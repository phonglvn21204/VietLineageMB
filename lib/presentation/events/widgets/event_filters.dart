import 'package:flutter/material.dart';
import '../../../shared_ui/widgets/app_dropdown.dart';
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
        AppDropdown<String>(
          value: controller.type ?? '',
          isExpanded: true,
          decoration:
              const InputDecoration(labelText: AppStrings.eventTypeLabel),
          items: [
            const DropdownMenuItem(value: '', child: Text(AppStrings.all)),
            for (final type in types)
              DropdownMenuItem(
                  value: type, child: Text(AppStrings.eventType(type))),
          ],
          onChanged: controller.controlsBusy
              ? null
              : (value) => controller.filters(
                  nextType: value == '' ? null : value,
                  nextStatus: controller.status),
        ),
        const SizedBox(height: AppSizes.small),
        AppDropdown<String>(
          value: controller.upcomingOnly
              ? 'PUBLISHED'
              : controller.owner != true && controller.status == 'DRAFT'
                  ? ''
                  : controller.status ?? '',
          isExpanded: true,
          decoration:
              const InputDecoration(labelText: AppStrings.eventStatusLabel),
          items: [
            const DropdownMenuItem(value: '', child: Text(AppStrings.all)),
            for (final status in statuses
                .where((value) => value != 'DRAFT' || controller.owner == true))
              DropdownMenuItem(
                  value: status, child: Text(AppStrings.eventStatus(status))),
          ],
          onChanged: controller.controlsBusy || controller.upcomingOnly
              ? null
              : (value) => controller.filters(
                  nextType: controller.type,
                  nextStatus: value == '' ? null : value),
        ),
      ]);
}
