import 'package:flutter/material.dart';
import '../../../domain/models/event_calendar.dart';
import '../../../domain/models/event_detail.dart';
import '../../../domain/models/event_finance.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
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

  Widget _step(int number, String title, String status, [String? time]) =>
      ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundColor: AppColors.goldSoft,
            foregroundColor: AppColors.goldText,
            child: Text('$number'),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: AppSizes.tiny),
            child: Text([status, if (time != null) time].join(' · ')),
          ));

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
      else if (current == null) ...[
        const Text(AppStrings.financePlanNotVisible),
        _step(1, AppStrings.financePlan, AppStrings.timelineNotConfirmed),
        _step(2, AppStrings.donationCampaigns, AppStrings.timelineNotConfirmed),
        _step(
            3, AppStrings.timelinePreparation, AppStrings.timelineNotConfirmed),
      ] else ...[
        _step(
            1,
            AppStrings.financePlan,
            current.state == 'DRAFT'
                ? AppStrings.timelineDraft
                : AppStrings.timelineBudgetApproved,
            DateFormatter.eventTime(current.approvedAt)),
        _step(
            2,
            AppStrings.donationCampaigns,
            switch (current.state) {
              'FUNDRAISING' => AppStrings.timelineFundraising,
              'CLOSED' || 'SETTLED' => AppStrings.timelineCollectionClosed,
              _ => AppStrings.timelineNotConfirmed,
            }),
        _step(
            3,
            AppStrings.timelinePreparation,
            current.items.isNotEmpty &&
                    current.items.every((item) => item.workState == 'DONE')
                ? AppStrings.timelineAllItemsDone
                : AppStrings.timelineNotConfirmed),
      ],
      _step(
          4,
          event.type == 'MEMORIAL'
              ? AppStrings.timelineMemorial
              : AppStrings.timelineEvent,
          eventLabel,
          DateFormatter.eventTime(event.startTime)),
      if (!busy && error == null && current == null)
        _step(5, AppStrings.financeReport, AppStrings.timelineNotConfirmed),
      if (current != null && !busy && error == null)
        _step(
            5,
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
