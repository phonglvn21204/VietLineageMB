import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../app/app_routes.dart';
import '../../../application/events/guest_events_controller.dart';
import '../widgets/guest_link_entry.dart';
import '../widgets/event_card.dart';
import '../../../shared_ui/widgets/app_section.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/feedback_views.dart';

class GuestEventsScreen extends StatefulWidget {
  const GuestEventsScreen({super.key});
  @override
  State<GuestEventsScreen> createState() => _GuestEventsScreenState();
}

class _GuestEventsScreenState extends State<GuestEventsScreen>
    with WidgetsBindingObserver {
  final _code = TextEditingController();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _code.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<GuestEventsController>().open();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<GuestEventsController>();
    final selected = controller.selected;
    return PopScope(
        canPop: selected == null && !controller.busy,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && selected != null && !controller.busy) {
            controller.closeDetail();
          }
        },
        child: Scaffold(
          appBar: AppBar(
              leading: selected == null
                  ? null
                  : BackButton(onPressed: controller.closeDetail),
              title: Text(selected == null
                  ? AppStrings.guestEvents
                  : AppStrings.eventDetail),
              actions: [
                IconButton(
                    tooltip: AppStrings.retry,
                    onPressed: controller.busy ? null : controller.open,
                    icon: const Icon(Icons.refresh))
              ]),
          body: SafeArea(
              child: RefreshIndicator(
                  onRefresh: controller.open,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSizes.medium),
                    itemCount:
                        1 + (selected == null ? controller.items.length : 0),
                    itemBuilder: (context, index) {
                      if (index > 0) {
                        final event = controller.items[index - 1];
                        return Card(
                            child: ListTile(
                                title: Text(event.name),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: AppSizes.small),
                                    EventDateBadge(startTime: event.startTime),
                                    const SizedBox(height: AppSizes.small),
                                    Text(AppStrings.eventType(event.type)),
                                    Text(DateFormatter.eventTime(
                                            event.startTime) ??
                                        AppStrings.notScheduled),
                                  ],
                                ),
                                onTap: controller.busy
                                    ? null
                                    : () => controller.detail(event.id)));
                      }
                      return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(AppStrings.guestNotice),
                            if (selected == null)
                              OutlinedButton(
                                onPressed: () => context.push<void>(
                                    AppRoutes.guestAlbums(controller.slug)),
                                child:
                                    const Text(AppStrings.publicPhotoLibrary),
                              ),
                            if (selected == null && !controller.busy)
                              const GuestLinkEntry(replace: true),
                            if (controller.busy) const LoadingView(),
                            if (controller.error != null)
                              Text(controller.error!),
                            if (controller.needsCode && !controller.busy) ...[
                              TextField(
                                  controller: _code,
                                  obscureText: true,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  maxLength: 43,
                                  decoration: const InputDecoration(
                                      labelText: AppStrings.guestAccessCode)),
                              FilledButton(
                                  onPressed: () {
                                    final code = _code.text;
                                    _code.clear();
                                    controller.unlock(code);
                                  },
                                  child: const Text(AppStrings.guestUnlock)),
                              TextButton(
                                  onPressed: controller.open,
                                  child: const Text(AppStrings.retry)),
                            ],
                            if (selected != null) ...[
                              TextButton(
                                  onPressed: controller.closeDetail,
                                  child: const Text(AppStrings.events)),
                              Card(
                                child: Padding(
                                  padding:
                                      const EdgeInsets.all(AppSizes.medium),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      EventDateBadge(
                                          startTime: selected.startTime),
                                      const SizedBox(height: AppSizes.gap),
                                      Text(selected.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineSmall),
                                      Text(AppStrings.eventType(selected.type)),
                                    ],
                                  ),
                                ),
                              ),
                              AppSection(
                                title: AppStrings.eventTimePlace,
                                children: [
                                  ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: const Text(AppStrings.start),
                                      subtitle: Text(DateFormatter.eventTime(
                                              selected.startTime) ??
                                          AppStrings.notScheduled)),
                                  ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: const Text(AppStrings.end),
                                      subtitle: Text(DateFormatter.eventTime(
                                              selected.endTime) ??
                                          AppStrings.notScheduled)),
                                ],
                              ),
                              AppSection(
                                title: AppStrings.eventNotes,
                                children: [
                                  Text(selected.description ?? AppStrings.none),
                                ],
                              ),
                            ] else if (!controller.busy &&
                                controller.error == null &&
                                controller.items.isEmpty)
                              const EmptyState(message: AppStrings.noEvents),
                          ]);
                    },
                  ))),
        ));
  }
}
