import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../application/events/event_calendar.dart';
import '../../../application/events/events_controller.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_colors.dart';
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
        LayoutBuilder(builder: (context, constraints) {
          final scaler = MediaQuery.textScalerOf(context);
          final dayStyle = theme.textTheme.bodyMedium!;
          final labelStyle = theme.textTheme.labelSmall!;
          Size measure(String value, TextStyle style) {
            final painter = TextPainter(
              text: TextSpan(text: value, style: style),
              textDirection: Directionality.of(context),
              textScaler: scaler,
            )..layout();
            final size = painter.size;
            painter.dispose();
            return size;
          }

          final daySize = measure('28', dayStyle);
          final labelWidth = AppStrings.weekdays
              .map((label) => measure(label, labelStyle).width)
              .reduce(math.max);
          final cellWidth =
              math.max(daySize.width, labelWidth) + AppSizes.small;
          final width = math.max(constraints.maxWidth, cellWidth * 7);
          final height = math.max(
              AppSizes.buttonHeight,
              daySize.height +
                  AppSizes.small * 2 +
                  measure('99', labelStyle).height +
                  6);
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
                width: width,
                child: Column(children: [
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
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7, mainAxisExtent: height),
                    itemCount: ((offset + count + 6) ~/ 7) * 7,
                    itemBuilder: (context, index) {
                      final day = index - offset + 1;
                      if (day < 1 || day > count) {
                        return const SizedBox.shrink();
                      }
                      final date = DateTime.utc(month.year, month.month, day);
                      final key = EventCalendar.dayKey(date);
                      final isSelected = selected != null &&
                          key == EventCalendar.dayKey(selected);
                      final events = controller.eventsOn(date);
                      final hasEvent = events.isNotEmpty;
                      final memorial =
                          events.any((event) => event.type == 'MEMORIAL');
                      final activity =
                          events.any((event) => event.type != 'MEMORIAL');
                      return Semantics(
                        label: AppStrings.calendarDayLabel(
                                day, month.month, month.year, hasEvent) +
                            (hasEvent
                                ? ', ${AppStrings.eventResultCount(events.length)}'
                                : ''),
                        button: true,
                        excludeSemantics: true,
                        onTap: () => controller.selectDay(date),
                        selected: isSelected,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppSizes.radius),
                          onTap: () => controller.selectDay(date),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                                color: isSelected ? AppColors.green : null,
                                border: key == today
                                    ? Border.all(
                                        color: AppColors.goldText, width: 2)
                                    : null,
                                borderRadius:
                                    BorderRadius.circular(AppSizes.radius)),
                            child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('$day',
                                      style: dayStyle.copyWith(
                                        color: isSelected
                                            ? Colors.white
                                            : null,
                                      )),
                                  if (hasEvent)
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        if (memorial)
                                          Icon(Icons.circle,
                                              size: 6,
                                              color: isSelected
                                                  ? AppColors.goldLight
                                                  : AppColors.goldText),
                                        if (activity)
                                          Icon(Icons.circle,
                                              size: 6,
                                              color: isSelected
                                                  ? AppColors.goldLight
                                                  : AppColors.green),
                                      ],
                                    ),
                                  if (events.length > 1)
                                    Text(
                                        events.length > 99
                                            ? '99+'
                                            : '${events.length}',
                                        style: labelStyle.copyWith(
                                          color: isSelected
                                              ? Colors.white
                                              : null,
                                        )),
                                ]),
                          ),
                        ),
                      );
                    },
                  ),
                ])),
          );
        }),
        const Wrap(
            spacing: AppSizes.small,
            runSpacing: AppSizes.small,
            children: [
              Text(AppStrings.memorial,
                  style: TextStyle(color: AppColors.goldText)),
              Text(AppStrings.calendarActivities,
                  style: TextStyle(color: AppColors.green)),
            ]),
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
