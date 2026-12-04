import 'package:flutter/material.dart';
import '../../../shared_ui/widgets/app_dropdown.dart';
import '../../../application/events/events_controller.dart';
import '../../../shared_ui/constants/app_assets.dart';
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

/// On narrow screens, keep the calendar and search visible above the fold.
class EventFilterLauncher extends StatelessWidget {
  const EventFilterLauncher({super.key, required this.controller});

  final EventsController controller;

  Future<void> _open(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.medium),
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppStrings.eventFiltersTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSizes.gap),
                EventFilters(controller: controller),
                const SizedBox(height: AppSizes.medium),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(AppStrings.confirm),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= AppSizes.filterBreakpoint) {
            return EventFilters(controller: controller);
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton.icon(
                onPressed: controller.controlsBusy
                    ? null
                    : () => _open(context),
                icon: const Icon(AppAssets.filterIcon),
                label: const Text(AppStrings.eventFiltersTitle),
              ),
              if (controller.type != null || controller.status != null)
                Wrap(
                  spacing: AppSizes.small,
                  runSpacing: AppSizes.small,
                  children: [
                    if (controller.type != null)
                      Chip(
                        label: Text(AppStrings.eventType(controller.type!)),
                      ),
                    if (controller.status != null)
                      Chip(
                        label: Text(AppStrings.eventStatus(controller.status!)),
                      ),
                  ],
                ),
            ],
          );
        },
      );
}
