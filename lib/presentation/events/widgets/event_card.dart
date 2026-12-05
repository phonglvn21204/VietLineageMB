import 'package:flutter/material.dart';
import '../../../domain/models/event_detail.dart';
import '../../../domain/models/event_calendar.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';

class EventDateBadge extends StatelessWidget {
  const EventDateBadge({super.key, required this.startTime});
  final String? startTime;

  @override
  Widget build(BuildContext context) {
    final date = DateFormatter.eventTime(startTime);
    final day = date?.split(' · ').first;
    final parts = day?.split('/');
    return Container(
      constraints: const BoxConstraints(minWidth: AppSizes.dateBadgeWidth),
      padding: const EdgeInsets.all(AppSizes.small),
      decoration: BoxDecoration(
        color: AppColors.heritageRed,
        borderRadius: BorderRadius.circular(AppSizes.controlRadius),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (parts != null && parts.length == 3) ...[
            Text(
              parts[0],
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                  ),
            ),
            Text(
              '${parts[1]}/${parts[2]}',
              style: const TextStyle(color: AppColors.goldSoft),
            ),
          ] else
            const Text(
              AppStrings.notScheduled,
              style: TextStyle(color: AppColors.goldSoft),
            ),
        ],
      ),
    );
  }
}

class EventStatusLabels extends StatelessWidget {
  const EventStatusLabels({super.key, required this.event});
  final EventDetail event;

  @override
  Widget build(BuildContext context) {
    final phase = EventCalendar.phase(event);
    return Wrap(
      spacing: AppSizes.small,
      runSpacing: AppSizes.small,
      children: [
        _EventLabel(
          text: AppStrings.eventType(event.type),
          foreground: AppColors.goldText,
          background: AppColors.goldSoft,
        ),
        _EventLabel(
          text: AppStrings.eventStatus(phase),
          foreground:
              event.status == 'CANCELLED' ? AppColors.danger : AppColors.green,
          background: event.status == 'CANCELLED'
              ? AppColors.dangerSoft
              : AppColors.greenSoft,
        ),
      ],
    );
  }
}

class _EventLabel extends StatelessWidget {
  const _EventLabel({
    required this.text,
    required this.foreground,
    required this.background,
  });
  final String text;
  final Color foreground, background;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppSizes.controlRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.small),
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      );
}

class EventCard extends StatelessWidget {
  const EventCard(
      {super.key,
      required this.event,
      required this.onTap,
      this.placeName,
      this.onEdit});
  final EventDetail event;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final String? placeName;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.medium),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final horizontal =
                    constraints.maxWidth >= AppSizes.bentoMinWidth * 2 &&
                        MediaQuery.textScalerOf(context).scale(1) <=
                            AppSizes.bentoTextScaleLimit &&
                        event.startTime != null;
                final badge = EventDateBadge(startTime: event.startTime);
                final details = _details(context);
                if (horizontal) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      badge,
                      const SizedBox(width: AppSizes.gap),
                      Expanded(child: details),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    badge,
                    const SizedBox(height: AppSizes.gap),
                    details,
                  ],
                );
              },
            ),
          ),
        ),
      );

  Widget _details(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            event.name,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSizes.small),
          EventStatusLabels(event: event),
          const SizedBox(height: AppSizes.gap),
          Text(DateFormatter.eventTime(event.startTime) ??
              AppStrings.notScheduled),
          if (event.endTime != null)
            Text(AppStrings.eventEnds(
                DateFormatter.eventTime(event.endTime) ??
                    AppStrings.notScheduled)),
          const SizedBox(height: AppSizes.small),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(AppAssets.locationIcon, color: AppColors.goldText),
              const SizedBox(width: AppSizes.small),
              Expanded(
                child: Text(placeName ??
                    (event.locationId == null
                        ? AppStrings.eventNoLocation
                        : AppStrings.eventLocationUnavailable)),
              ),
            ],
          ),
          Wrap(spacing: AppSizes.small, children: [
            TextButton(
                onPressed: onTap,
                child: const Text(AppStrings.eventDetail)),
            if (onEdit != null)
              TextButton(
                  onPressed: onEdit,
                  child: const Text(AppStrings.editEvent)),
          ]),
        ],
      );
}
