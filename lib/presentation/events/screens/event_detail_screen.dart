import 'package:flutter/material.dart';
import '../../../shared_ui/widgets/app_section.dart';
import '../widgets/event_card.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_routes.dart';
import '../../../application/events/event_detail_controller.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/widgets/heritage_hero.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../widgets/event_location_card.dart';
import '../widgets/event_timeline.dart';
import '../widgets/event_detail_tabs.dart';
import '../widgets/reminder_card.dart';

class EventDetailScreen extends StatelessWidget {
  const EventDetailScreen({super.key, this.financeBuilder});

  final EventDetailFinanceBuilder? financeBuilder;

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

  Future<void> _manage(BuildContext context, EventDetailController controller,
      {required bool delete}) async {
    final label =
        delete ? AppStrings.eventDeleteDraft : AppStrings.eventCancelPublished;
    final current = controller.event;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(label),
        content: Text(delete
            ? AppStrings.eventDeleteDraftConfirm
            : AppStrings.eventCancelConfirm),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(AppStrings.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(label)),
        ],
      ),
    );
    if (confirmed != true ||
        !context.mounted ||
        !controller.active ||
        !identical(current, controller.event)) {
      return;
    }
    final success = await controller.manage(delete: delete);
    if (!context.mounted || !success) return;
    if (delete) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.workspace(controller.clanId));
      }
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
    final information = event == null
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
                        const HeritageHero(
                          title: AppStrings.eventDetail,
                          description: AppStrings.eventsHint,
                          illustrationLabel: AppStrings.templeIllustration,
                        ),
                        const SizedBox(height: AppSizes.gap),
                        Card(
                          color: AppColors.surface,
                          child: Padding(
                            padding: const EdgeInsets.all(AppSizes.medium),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                EventDateBadge(startTime: event.startTime),
                                const SizedBox(height: AppSizes.gap),
                                Text(event.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                            color: AppColors.heritageRed)),
                                const SizedBox(height: AppSizes.gap),
                                EventStatusLabels(event: event),
                              ],
                            ),
                          ),
                        ),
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
                            OutlinedButton(
                              onPressed: controller.busy ||
                                      controller.managementBlocked
                                  ? null
                                  : () => _manage(context, controller,
                                      delete: event.status == 'DRAFT'),
                              child: Text(event.status == 'DRAFT'
                                  ? AppStrings.eventDeleteDraft
                                  : AppStrings.eventCancelPublished),
                            ),
                          ]),
                        if (controller.busy) const LoadingView(),
                        if (controller.error != null)
                          ErrorRetryView(
                              message: controller.error!,
                              onRetry: controller.open),
                        AppSection(
                          title: AppStrings.eventTimePlace,
                          children: [
                            const Text(AppStrings.vietnamTime),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(AppStrings.start),
                              subtitle: Text(
                                  DateFormatter.eventTime(event.startTime) ??
                                      AppStrings.notScheduled),
                            ),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(AppStrings.end),
                              subtitle: Text(
                                  DateFormatter.eventTime(event.endTime) ??
                                      AppStrings.notScheduled),
                            ),
                          ],
                        ),
                        EventTimeline(
                            event: event,
                            plan: controller.financePlan,
                            busy: controller.busy,
                            error: controller.financeError,
                            onRetry: controller.open),
                        EventLocationCard(
                            place: controller.place,
                            error: controller.placeError),
                        if (event.type == 'MEMORIAL' || event.memberId != null)
                          AppSection(
                            title: event.type == 'MEMORIAL'
                                ? AppStrings.memorialMember
                                : AppStrings.memberLabel,
                            children: [
                              Text(controller.member?.name ??
                                  (event.memberId == null
                                      ? AppStrings.noSelection
                                      : AppStrings.memberUnknown)),
                              if (controller.member?.generationLevel != null)
                                Text(AppStrings.eventGeneration(
                                    controller.member!.generationLevel!)),
                              if (controller.member?.dateOfBirth != null ||
                                  controller.member?.dateOfDeath != null)
                                Text(AppStrings.eventLifeDates(
                                    controller.member?.dateOfBirth,
                                    controller.member?.dateOfDeath)),
                            ],
                          ),
                        AppSection(
                          title: AppStrings.eventOrganizer,
                          children: [
                            if (event.organizerId != null)
                              Text(AppStrings.eventCreator(event.organizerId!)),
                            const Text(AppStrings.responsibleLabel),
                            Text(event.responsibleName ??
                                (event.responsibleUserId == null
                                    ? AppStrings.unassigned
                                    : AppStrings.optionId(
                                        event.responsibleUserId!))),
                          ],
                        ),
                        AppSection(
                          title: AppStrings.eventNotes,
                          children: [
                            Text(event.description ?? AppStrings.none),
                          ],
                        ),
                        OutlinedButton.icon(
                          onPressed: () => context.push<void>(
                              AppRoutes.donations(event.clanId,
                                  eventId: event.id)),
                          icon: const Icon(Icons.volunteer_activism_outlined),
                          label: const Text(AppStrings.donationCampaigns),
                        ),
                        if (financeBuilder == null)
                          OutlinedButton.icon(
                          onPressed: () async {
                            await context.push<void>(
                                AppRoutes.eventFinance(event.clanId, event.id));
                            if (context.mounted && controller.active) {
                              await controller.open();
                            }
                          },
                          icon:
                              const Icon(Icons.account_balance_wallet_outlined),
                          label: const Text(AppStrings.financeEvent),
                        ),
                        if (financeBuilder == null && controller.owner == true)
                          OutlinedButton.icon(
                              onPressed: () async {
                                await context.push<void>(
                                    AppRoutes.eventFinanceManage(
                                        event.clanId, event.id));
                                if (context.mounted && controller.active) {
                                  await controller.open();
                                }
                              },
                              icon: const Icon(Icons.edit_note),
                              label: const Text(AppStrings.financeManage)),
                        OutlinedButton.icon(
                            onPressed: () => context.push<void>(
                                AppRoutes.eventMedia(event.clanId, event.id)),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text(AppStrings.eventMedia)),
                        ReminderCard(controller: controller),
                      ]),
                );
    final buildFinance = financeBuilder;
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.eventDetail)),
      body: SafeArea(
        child: event == null || buildFinance == null
            ? information
            : EventDetailTabs(
                key: ValueKey(event.id),
                owner: controller.owner == true,
                information: information,
                financeBuilder: buildFinance,
                onReturnToInformation: controller.refreshFinancePlan,
              ),
      ),
    );
  }
}
