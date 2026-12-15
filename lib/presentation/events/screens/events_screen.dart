import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_routes.dart';
import '../../../application/events/events_controller.dart';
import '../../../application/events/event_calendar.dart';
import '../../../domain/repositories/event_feature_repository.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../../shared_ui/widgets/heritage_hero.dart';
import '../widgets/event_card.dart';
import '../widgets/event_overview_cards.dart';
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

class _EventsBody extends StatefulWidget {
  const _EventsBody();

  @override
  State<_EventsBody> createState() => _EventsBodyState();
}

class _EventsBodyState extends State<_EventsBody> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearSearch(EventsController controller) {
    _search.clear();
    controller.search('');
  }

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
                    const HeritageHero(
                      title: AppStrings.eventCalendar,
                      description: AppStrings.eventsHint,
                      illustrationLabel: AppStrings.templeIllustration,
                    ),
                    const SizedBox(height: AppSizes.medium),
                    if (!controller.controlsBusy && controller.owner != null)
                      EventOverviewCards(
                          key: ValueKey((
                            controller.clanId,
                            controller.overviewRevision,
                            controller.month
                          )),
                          repository: controller.repository,
                          clanId: controller.clanId,
                          month: controller.month,
                          owner: controller.owner == true),
                    if (controller.owner == true)
                      FilledButton.icon(
                        onPressed: controller.controlsBusy
                            ? null
                            : () => _open(context, controller,
                                AppRoutes.eventCreate(controller.clanId)),
                        icon: const Icon(Icons.add),
                        label: const Text(AppStrings.newEvent),
                      ),
                    if (controller.owner == true)
                      OutlinedButton(
                        onPressed: controller.controlsBusy
                            ? null
                            : () => _open(context, controller,
                                AppRoutes.locations(controller.clanId)),
                        child: const Text(AppStrings.locationsManage),
                      ),
                    Wrap(
                      spacing: AppSizes.small,
                      children: [
                        ChoiceChip(
                          label: const Text(AppStrings.calendarMode),
                          selected: !controller.upcomingOnly &&
                              !controller.unscheduledOnly &&
                              controller.calendar,
                          onSelected: controller.controlsBusy
                              ? null
                              : (_) => controller.showMonth(asCalendar: true),
                        ),
                        ChoiceChip(
                          label: const Text(AppStrings.listMode),
                          selected: !controller.upcomingOnly &&
                              !controller.unscheduledOnly &&
                              !controller.calendar,
                          onSelected: controller.controlsBusy
                              ? null
                              : (_) => controller.showMonth(asCalendar: false),
                        ),
                        ChoiceChip(
                          label: const Text(AppStrings.upcoming),
                          selected: controller.upcomingOnly,
                          onSelected: controller.controlsBusy
                              ? null
                              : (selected) {
                                  if (selected) controller.showUpcoming();
                                },
                        ),
                        if (controller.owner == true)
                          ChoiceChip(
                            label: const Text(AppStrings.unscheduled),
                            selected: controller.unscheduledOnly,
                            onSelected: controller.controlsBusy
                                ? null
                                : (selected) {
                                    if (selected) controller.showUnscheduled();
                                  },
                          ),
                      ],
                    ),
                    if (controller.ownerError != null)
                      ErrorRetryView(
                          message: controller.ownerError == AppStrings.forbidden
                              ? AppStrings.forbidden
                              : AppStrings.permissionUnknown,
                          onRetry: controller.open),
                    const SizedBox(height: AppSizes.small),
                    TextField(
                      controller: _search,
                      onChanged: controller.search,
                      decoration: InputDecoration(
                        labelText: AppStrings.eventSearch,
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: controller.hasSearch
                            ? IconButton(
                                tooltip: AppStrings.clearSearch,
                                onPressed: () => _clearSearch(controller),
                                icon: const Icon(Icons.clear),
                              )
                            : null,
                      ),
                    ),
                    if (controller.placeError != null)
                      const Text(AppStrings.placeSearchUnavailable),
                    const SizedBox(height: AppSizes.small),
                    EventFilterLauncher(controller: controller),
                    const Text(AppStrings.vietnamTime),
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
                      ]),
                    if (!controller.calendar &&
                        !controller.upcomingOnly &&
                        !controller.unscheduledOnly)
                      TextButton(
                          onPressed: () => controller.selectDay(null),
                          child: const Text(AppStrings.allDays)),
                    if (!controller.upcomingOnly &&
                        !controller.unscheduledOnly &&
                        controller.selectedDay != null)
                      Text(AppStrings.eventSelectedDay(
                          EventCalendar.dayKey(controller.selectedDay!))),
                    if (!controller.controlsBusy && controller.error == null)
                      Text(AppStrings.eventResultCount(visible.length),
                          style: Theme.of(context).textTheme.titleMedium),
                    if (controller.controlsBusy) const LoadingView(),
                    if (controller.error != null)
                      ErrorRetryView(
                          message: controller.error!, onRetry: controller.open),
                    if (!controller.controlsBusy &&
                        controller.error == null &&
                        visible.isEmpty)
                      if (controller.hasSearch || controller.filterCount > 0)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const EmptyState(
                                message: AppStrings.noMatchingEvents),
                            if (controller.hasSearch)
                              TextButton(
                                onPressed: () => _clearSearch(controller),
                                child: const Text(AppStrings.clearSearch),
                              ),
                            if (controller.filterCount > 0)
                              OutlinedButton(
                                onPressed: () => controller.filters(),
                                child: const Text(AppStrings.clearFilters),
                              ),
                          ],
                        )
                      else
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
                        onEdit: controller.owner == true &&
                                visible[index].status != 'CANCELLED'
                            ? () => _open(
                                context,
                                controller,
                                AppRoutes.eventEdit(
                                    controller.clanId, visible[index].id))
                            : null,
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
