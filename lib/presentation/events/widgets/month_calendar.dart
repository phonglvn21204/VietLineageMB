import 'package:flutter/material.dart';
import '../../../application/events/event_calendar.dart';
import '../../../application/events/events_controller.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class MonthCalendar extends StatelessWidget {
  const MonthCalendar({super.key, required this.controller});
  final EventsController controller;

  @override
  Widget build(BuildContext context) {
    final month = controller.month;
    final offset = month.weekday - 1;
    final count = DateTime.utc(month.year, month.month + 1, 0).day;
    final today = EventCalendar.dayKey(EventCalendar.vietnamNow());
    final selected = controller.selectedDay;
    final theme = Theme.of(context);
    return Card(
        child: Padding(
      padding: const EdgeInsets.all(AppSizes.small),
      child: Column(children: [
        Row(children: [
          IconButton(
              tooltip: AppStrings.previousMonth,
              onPressed:
                  controller.controlsBusy ? null : () => controller.move(-1),
              icon: const Icon(Icons.chevron_left)),
          Expanded(
              child: Text(AppStrings.monthLabel(month.year, month.month),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium)),
          IconButton(
              tooltip: AppStrings.nextMonth,
              onPressed:
                  controller.controlsBusy ? null : () => controller.move(1),
              icon: const Icon(Icons.chevron_right)),
        ]),
        Row(children: [
          for (final label in AppStrings.weekdays)
            Expanded(
                child: Text(label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall)),
        ]),
        const SizedBox(height: AppSizes.small),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7, mainAxisExtent: 48),
          itemCount: ((offset + count + 6) ~/ 7) * 7,
          itemBuilder: (context, index) {
            final day = index - offset + 1;
            if (day < 1 || day > count) return const SizedBox.shrink();
            final date = DateTime.utc(month.year, month.month, day);
            final key = EventCalendar.dayKey(date);
            final isSelected =
                selected != null && key == EventCalendar.dayKey(selected);
            final hasEvent = controller.items
                .any((event) => EventCalendar.covers(event, date));
            return Semantics(
              label: AppStrings.dayLabel(day, month.month, month.year),
              selected: isSelected,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppSizes.radius),
                onTap: () => controller.selectDay(date),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                      color: isSelected
                          ? theme.colorScheme.primaryContainer
                          : null,
                      border: key == today
                          ? Border.all(color: theme.colorScheme.primary)
                          : null,
                      borderRadius: BorderRadius.circular(AppSizes.radius)),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('$day', style: theme.textTheme.bodyMedium),
                        if (hasEvent)
                          Icon(Icons.circle,
                              size: 6, color: theme.colorScheme.primary),
                      ]),
                ),
              ),
            );
          },
        ),
        Wrap(spacing: AppSizes.small, children: [
          TextButton(
              onPressed: controller.controlsBusy ? null : controller.today,
              child: const Text(AppStrings.today)),
          TextButton(
              onPressed: () => controller.selectDay(null),
              child: const Text(AppStrings.allDays)),
        ]),
      ]),
    ));
  }
}
