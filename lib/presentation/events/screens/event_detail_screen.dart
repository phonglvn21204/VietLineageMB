import 'package:flutter/material.dart';
import '../../../domain/models/event_calendar.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_routes.dart';
import '../../../application/events/event_detail_controller.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../widgets/event_location_card.dart';
import '../widgets/reminder_card.dart';

class EventDetailScreen extends StatelessWidget {
  const EventDetailScreen({super.key});

  Future<void> _publish(
      BuildContext context, EventDetailController controller) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text(AppStrings.publish),
              content: const Text(AppStrings.publishConfirm),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text(AppStrings.cancel)),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text(AppStrings.publish)),
              ],
            ));
    if (confirmed != true || !context.mounted || !controller.active) return;
    await controller.publish();
    if (context.mounted &&
        controller.event?.status == 'PUBLISHED' &&
        controller.error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(AppStrings.eventPublished)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<EventDetailController>();
    final raw = controller.event;
    final event = raw != null &&
            (raw.status == 'DRAFT' || raw.startTime == null) &&
            controller.owner != true
        ? null
        : raw;
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.eventDetail)),
      body: SafeArea(
          child: event == null
              ? controller.busy
                  ? const Center(child: LoadingView())
                  : Center(
                      child: ErrorRetryView(
                          message: controller.error ??
                              (raw != null
                                  ? AppStrings.permissionUnknown
                                  : AppStrings.unknownError),
                          onRetry: controller.open))
              : RefreshIndicator(
                  onRefresh: controller.open,
                  child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(AppSizes.medium),
                      children: [
                        Text(event.name,
                            style: Theme.of(context).textTheme.headlineSmall),
                        Text(
                            '${AppStrings.eventType(event.type)} · ${AppStrings.eventStatus(EventCalendar.phase(event))}'),
                        const SizedBox(height: AppSizes.medium),
                        if (controller.ownerError != null)
                          ErrorRetryView(
                              message: AppStrings.permissionUnknown,
                              onRetry: controller.open),
                        if (controller.owner == true &&
                            event.status != 'CANCELLED')
                          Wrap(spacing: AppSizes.small, children: [
                            OutlinedButton.icon(
                                onPressed: controller.busy
                                    ? null
                                    : () async {
                                        await context.push<Object?>(
                                            AppRoutes.eventEdit(
                                                event.clanId, event.id));
                                        if (context.mounted &&
                                            controller.active) {
                                          await controller.open();
                                        }
                                      },
                                icon: const Icon(Icons.edit_outlined),
                                label: const Text(AppStrings.editEvent)),
                            if (event.status == 'DRAFT')
                              FilledButton(
                                  onPressed: controller.busy
                                      ? null
                                      : () => _publish(context, controller),
                                  child: const Text(AppStrings.publish)),
                          ]),
                        if (controller.busy) const LoadingView(),
                        if (controller.error != null)
                          ErrorRetryView(
                              message: controller.error!,
                              onRetry: controller.open),
                        Card(
                            child: Padding(
                          padding: const EdgeInsets.all(AppSizes.medium),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(AppStrings.vietnamTime),
                                ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(Icons.schedule),
                                    title: const Text(AppStrings.start),
                                    subtitle: Text(DateFormatter.eventTime(
                                            event.startTime) ??
                                        AppStrings.notScheduled)),
                                ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(Icons.schedule),
                                    title: const Text(AppStrings.end),
                                    subtitle: Text(DateFormatter.eventTime(
                                            event.endTime) ??
                                        AppStrings.notScheduled)),
                                ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(event.type == 'MEMORIAL'
                                        ? AppStrings.memorialMember
                                        : AppStrings.memberLabel),
                                    subtitle: Text(controller.member?.name ??
                                        (event.memberId == null
                                            ? AppStrings.noSelection
                                            : AppStrings.memberUnknown))),
                                ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title:
                                        const Text(AppStrings.responsibleLabel),
                                    subtitle: Text(event.responsibleName ??
                                        (event.responsibleUserId == null
                                            ? AppStrings.unassigned
                                            : AppStrings.optionId(
                                                event.responsibleUserId!)))),
                                const Text(AppStrings.eventDescription),
                                Text(event.description ?? AppStrings.none),
                              ]),
                        )),
                        EventLocationCard(
                            place: controller.place,
                            error: controller.placeError),
                        ReminderCard(controller: controller),
                      ]),
                )),
    );
  }
}
