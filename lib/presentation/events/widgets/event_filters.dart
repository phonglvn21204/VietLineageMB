import 'package:flutter/material.dart';
import '../../../shared_ui/widgets/app_dropdown.dart';
import '../../../application/events/events_controller.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class EventFilters extends StatefulWidget {
  const EventFilters({super.key, required this.controller});
  final EventsController controller;
  static const types = ['MEMORIAL', 'CLAN_MEETING', 'CLAN_ACTIVITY', 'OTHER'];
  static const statuses = [
    'UPCOMING',
    'ONGOING',
    'PAST',
    'DRAFT',
    'PUBLISHED',
    'CANCELLED'
  ];

  @override
  State<EventFilters> createState() => _EventFiltersState();
}

class _EventFiltersState extends State<EventFilters> {
  late String? _type = widget.controller.type;
  late String? _status = widget.controller.status;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final allowedStatus =
        _status == 'DRAFT' && controller.owner != true ? null : _status;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(AppStrings.eventFiltersTitle,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSizes.gap),
            AppDropdown<String>(
              value: _type ?? '',
              decoration:
                  const InputDecoration(labelText: AppStrings.eventTypeLabel),
              items: [
                const DropdownMenuItem(value: '', child: Text(AppStrings.all)),
                for (final type in EventFilters.types)
                  DropdownMenuItem(
                      value: type, child: Text(AppStrings.eventType(type))),
              ],
              onChanged: (value) =>
                  setState(() => _type = value == '' ? null : value),
            ),
            const SizedBox(height: AppSizes.gap),
            AppDropdown<String>(
              value:
                  controller.upcomingOnly ? 'PUBLISHED' : allowedStatus ?? '',
              decoration:
                  const InputDecoration(labelText: AppStrings.eventStatusLabel),
              items: [
                const DropdownMenuItem(
                    value: '', child: Text(AppStrings.eventsExceptCancelled)),
                for (final status in EventFilters.statuses.where(
                    (value) => value != 'DRAFT' || controller.owner == true))
                  DropdownMenuItem(
                      value: status,
                      child: Text(AppStrings.eventStatus(status))),
              ],
              onChanged: controller.upcomingOnly
                  ? null
                  : (value) =>
                      setState(() => _status = value == '' ? null : value),
            ),
            const SizedBox(height: AppSizes.medium),
            OutlinedButton(
              onPressed: () => setState(() {
                _type = null;
                _status = null;
              }),
              child: const Text(AppStrings.resetFilters),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                context,
                (type: _type, status: allowedStatus),
              ),
              child: const Text(AppStrings.applyFilters),
            ),
          ],
        ),
      ),
    );
  }
}

class EventFilterLauncher extends StatelessWidget {
  const EventFilterLauncher({super.key, required this.controller});
  final EventsController controller;

  Future<void> _open(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final result = await showModalBottomSheet<({String? type, String? status})>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => EventFilters(controller: controller),
    );
    if (result == null || !context.mounted || !controller.active) return;
    await controller.filters(nextType: result.type, nextStatus: result.status);
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: controller.controlsBusy ? null : () => _open(context),
        icon: const Icon(AppAssets.filterIcon),
        label: Text(controller.filterCount == 0
            ? AppStrings.eventFiltersTitle
            : AppStrings.activeFilters(controller.filterCount)),
      );
}
