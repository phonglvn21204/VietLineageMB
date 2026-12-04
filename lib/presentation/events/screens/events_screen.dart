import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_routes.dart';
import '../../../application/events/events_controller.dart';
import '../../../domain/repositories/event_feature_repository.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../widgets/event_card.dart';
import '../widgets/event_filters.dart';
import '../widgets/month_calendar.dart';

class EventsScreen extends StatelessWidget {
  const EventsScreen({super.key, required this.clanId});
  final int clanId;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        key: ValueKey(clanId),
        create: (context) =>
            EventsController(clanId, context.read<EventFeatureRepository>())
              ..open(),
        child: const _EventsBody(),
      );
}

class _EventsBody extends StatelessWidget {
  const _EventsBody();

  Future<void> _open(
      BuildContext context, EventsController controller, String path) async {
    final result = await context.push<Object?>(path);
    if (!context.mounted || !controller.active) return;
    if (path == AppRoutes.eventCreate(controller.clanId) && result is int) {
      await context
          .push<Object?>(AppRoutes.eventDetail(controller.clanId, result));
    }
    if (context.mounted && controller.active) await controller.open();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<EventsController>();
    final visible = controller.visible;
    return RefreshIndicator(
      onRefresh: controller.open,
      child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
                padding: const EdgeInsets.all(AppSizes.medium),
                sliver: SliverToBoxAdapter(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(AppStrings.eventCalendar,
                        style: Theme.of(context).textTheme.headlineSmall),
                    const Text(AppStrings.vietnamTime),
                    Wrap(spacing: AppSizes.small, children: [
                      if (controller.owner == true)
                        FilledButton.icon(
                            onPressed: controller.controlsBusy
                                ? null
                                : () => _open(context, controller,
                                    AppRoutes.eventCreate(controller.clanId)),
                            icon: const Icon(Icons.add),
                            label: const Text(AppStrings.newEvent)),
                      TextButton(
                          onPressed: controller.controlsBusy
                              ? null
                              : controller.showUpcoming,
                          child: Text(controller.upcomingOnly
                              ? AppStrings.calendarMode
                              : AppStrings.upcoming)),
                      if (controller.owner == true)
                        TextButton(
                            onPressed: controller.controlsBusy
                                ? null
                                : controller.showUnscheduled,
                            child: Text(controller.unscheduledOnly
                                ? AppStrings.calendarMode
                                : AppStrings.unscheduled)),
                      if (!controller.unscheduledOnly &&
                          !controller.upcomingOnly)
                        Wrap(
                          spacing: AppSizes.small,
                          children: [
                            ChoiceChip(
                              label: const Text(AppStrings.calendarMode),
                              selected: controller.calendar,
                              onSelected: controller.controlsBusy
                                  ? null
                                  : (_) {
                                      if (!controller.calendar) {
                                        controller.toggleCalendar();
                                      }
                                    },
                            ),
                            ChoiceChip(
                              label: const Text(AppStrings.listMode),
                              selected: !controller.calendar,
                              onSelected: controller.controlsBusy
                                  ? null
                                  : (_) {
                                      if (controller.calendar) {
                                        controller.toggleCalendar();
                                      }
                                    },
                            ),
                          ],
                        ),
                    ]),
                    if (controller.ownerError != null)
                      ErrorRetryView(
                          message: AppStrings.permissionUnknown,
                          onRetry: controller.open),
                    const SizedBox(height: AppSizes.small),
                    TextField(
                        onChanged: controller.search,
                        decoration: const InputDecoration(
                            labelText: AppStrings.eventSearch,
                            prefixIcon: Icon(Icons.search))),
                    if (controller.placeError != null)
                      const Text(AppStrings.placeSearchUnavailable),
                    const SizedBox(height: AppSizes.small),
                    LayoutBuilder(
                      builder: (context, constraints) =>
                          constraints.maxWidth >= AppSizes.filterBreakpoint
                              ? EventFilters(controller: controller)
                              : OutlinedButton.icon(
                                  onPressed: controller.controlsBusy
                                      ? null
                                      : () => showModalBottomSheet<void>(
                                            context: context,
                                            useSafeArea: true,
                                            isScrollControlled: true,
                                            builder: (context) => SafeArea(
                                              child: SingleChildScrollView(
                                                padding: const EdgeInsets.all(
                                                    AppSizes.medium),
                                                child: ListenableBuilder(
                                                  listenable: controller,
                                                  builder: (context, _) =>
                                                      Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .stretch,
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        AppStrings
                                                            .eventFiltersTitle,
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .titleLarge,
                                                      ),
                                                      const SizedBox(
                                                          height: AppSizes.gap),
                                                      EventFilters(
                                                          controller:
                                                              controller),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                  icon: const Icon(AppAssets.filterIcon),
                                  label: const Text(
                                      AppStrings.eventFiltersTitle),
                                ),
                    ),
                    if (controller.upcomingOnly)
                      const Text(AppStrings.upcomingWindow)
                    else if (controller.unscheduledOnly)
                      const Text(AppStrings.unscheduled)
                    else if (controller.calendar)
                      MonthCalendar(controller: controller)
                    else
                      Row(children: [
                        IconButton(
                            tooltip: AppStrings.previousMonth,
                            onPressed: controller.controlsBusy
                                ? null
                                : () => controller.move(-1),
                            icon: const Icon(Icons.chevron_left)),
                        Expanded(
                            child: Text(
                                AppStrings.monthLabel(controller.month.year,
                                    controller.month.month),
                                textAlign: TextAlign.center)),
                        IconButton(
                            tooltip: AppStrings.nextMonth,
                            onPressed: controller.controlsBusy
                                ? null
                                : () => controller.move(1),
                            icon: const Icon(Icons.chevron_right)),
                        TextButton(
                            onPressed: () => controller.selectDay(null),
                            child: const Text(AppStrings.allDays)),
                      ]),
                    if (controller.controlsBusy) const LoadingView(),
                    if (controller.error != null)
                      ErrorRetryView(
                          message: controller.error!, onRetry: controller.open),
                    if (!controller.controlsBusy &&
                        controller.error == null &&
                        visible.isEmpty)
                      EmptyState(
                          message: controller.selectedDay == null
                              ? AppStrings.noEvents
                              : AppStrings.noDayEvents),
                  ],
                ))),
            SliverPadding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppSizes.medium),
                sliver: SliverList.builder(
                    itemCount: visible.length,
                    itemBuilder: (context, index) => EventCard(
                        event: visible[index],
                        placeName: controller.placeName(visible[index]),
                        onTap: () => _open(
                            context,
                            controller,
                            AppRoutes.eventDetail(
                                controller.clanId, visible[index].id))))),
            const SliverToBoxAdapter(child: SizedBox(height: AppSizes.medium)),
          ]),
    );
  }
}
