import 'package:flutter/material.dart';
import '../../../domain/models/event_calendar.dart';
import '../../../domain/models/event_detail.dart';
import '../../../domain/models/event_finance.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/app_section.dart';
import '../../../shared_ui/widgets/feedback_views.dart';

class EventTimeline extends StatelessWidget {
  const EventTimeline(
      {super.key,
      required this.event,
      required this.plan,
      required this.busy,
      required this.error,
      required this.onRetry});
  final EventDetail event;
  final FinancePlan? plan;
  final bool busy;
  final String? error;
  final VoidCallback onRetry;

  Widget _step(String title, String status, [String? time]) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.circle_outlined),
      title: Text(title),
      subtitle: Text([status, if (time != null) time].join(' · ')));

  @override
  Widget build(BuildContext context) {
    final current = plan;
    final phase = EventCalendar.phase(event);
    final eventLabel = switch (phase) {
      'DRAFT' => AppStrings.timelineDraft,
      'CANCELLED' => AppStrings.timelineCancelled,
      'UPCOMING' => AppStrings.timelineUpcoming,
      'ONGOING' => AppStrings.timelineOngoing,
      'PAST' => AppStrings.timelineScheduledPast,
      _ => AppStrings.notScheduled,
    };
    return AppSection(title: AppStrings.eventTimeline, children: [
      const Text(AppStrings.vietnamTime),
      if (event.status == 'DRAFT' || event.status == 'CANCELLED')
        Text(eventLabel),
      if (busy)
        const LoadingView()
      else if (error != null)
        ErrorRetryView(message: error!, onRetry: onRetry)
      else if (current == null)
        const Text(AppStrings.financePlanNotVisible)
      else ...[
        _step(
            AppStrings.financePlan,
            current.state == 'DRAFT'
                ? AppStrings.timelineDraft
                : AppStrings.timelineBudgetApproved,
            DateFormatter.eventTime(current.approvedAt)),
        _step(
            AppStrings.donationCampaigns,
            switch (current.state) {
              'FUNDRAISING' => AppStrings.timelineFundraising,
              'CLOSED' || 'SETTLED' => AppStrings.timelineCollectionClosed,
              _ => AppStrings.timelineNotConfirmed,
            }),
        _step(
            AppStrings.timelinePreparation,
            current.items.isNotEmpty &&
                    current.items.every((item) => item.workState == 'DONE')
                ? AppStrings.timelineAllItemsDone
                : AppStrings.timelineNotConfirmed),
      ],
      _step(
          event.type == 'MEMORIAL'
              ? AppStrings.timelineMemorial
              : AppStrings.timelineEvent,
          eventLabel,
          DateFormatter.eventTime(event.startTime)),
      if (current != null && !busy && error == null)
        _step(
            AppStrings.financeReport,
            current.state == 'SETTLED'
                ? AppStrings.financeSnapshot
                : current.state == 'CLOSED'
                    ? AppStrings.timelineCollectionClosed
                    : AppStrings.timelineNotConfirmed,
            DateFormatter.eventTime(current.settledAt)),
    ]);
  }
}
