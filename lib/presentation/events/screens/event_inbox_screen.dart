import 'dart:async';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/widgets/workspace_heading.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_routes.dart';
import '../widgets/event_preferences.dart';
import 'package:provider/provider.dart';
import '../../../application/events/event_inbox_controller.dart';
import '../../../domain/models/event_reminder.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/paged_list.dart';

class EventInboxScreen extends StatefulWidget {
  const EventInboxScreen({super.key});

  @override
  State<EventInboxScreen> createState() => _EventInboxScreenState();
}

class _EventInboxScreenState extends State<EventInboxScreen> {
  String _query = '';
  bool _unread = false;

  String _title(EventNotice notice) => notice.title.trim() == 'Event reminder'
      ? AppStrings.genericReminder
      : notice.title;
  Future<void> _open(BuildContext context, EventInboxController controller,
      EventNotice notice) async {
    final event = await controller.resolve(notice);
    if (event == null || !context.mounted || !controller.active) return;
    final navigation =
        context.push<Object?>(AppRoutes.eventDetail(event.clanId, event.id));
    if (notice.status == 'SENT') {
      unawaited(controller.read(notice.id));
    }
    await navigation;
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<EventInboxController>();
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.inbox)),
      body: SafeArea(
          child: Column(children: [
        if (controller.error != null)
          Text(controller.error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
        Expanded(
            child: PagedList<EventNotice>(
          controller: controller.pages,
          emptyText: _unread || _query.isNotEmpty
              ? AppStrings.notificationNoMatch
              : AppStrings.noNotices,
          matches: (notice) =>
              (!_unread || notice.status == 'SENT') &&
              _title(notice).toLowerCase().contains(_query),
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const WorkspaceHeading(
                title: AppStrings.noticesTitle,
                description: AppStrings.noticesSubtitle,
                icon: AppAssets.noticesIcon,
              ),
              const SizedBox(height: AppSizes.gap),
              TextField(
                onChanged: (text) =>
                    setState(() => _query = text.trim().toLowerCase()),
                decoration: const InputDecoration(
                  hintText: AppStrings.notificationSearch,
                  prefixIcon: Icon(AppAssets.searchIcon),
                ),
              ),
              const SizedBox(height: AppSizes.small),
              Wrap(
                spacing: AppSizes.small,
                children: [
                  ChoiceChip(
                    label: const Text(AppStrings.notificationAll),
                    selected: !_unread,
                    onSelected: (_) => setState(() => _unread = false),
                  ),
                  ChoiceChip(
                    label: const Text(AppStrings.notificationUnread),
                    selected: _unread,
                    onSelected: (_) => setState(() => _unread = true),
                  ),
                ],
              ),
              Card(
                child: ExpansionTile(
                  title: const Text(AppStrings.notificationPreferences),
                  children: [EventPreferences(controller: controller)],
                ),
              ),
            ],
          ),
          itemBuilder: (context, notice) => Card(
              color: notice.status == 'SENT' ? AppColors.greenSoft : null,
              child: ListTile(
                onTap: controller.busy
                    ? null
                    : () => _open(context, controller, notice),
                leading: Icon(notice.status == 'READ'
                    ? Icons.mark_email_read_outlined
                    : Icons.notifications_outlined),
                title: Text(
                  _title(notice),
                  style: notice.status == 'SENT'
                      ? const TextStyle(fontWeight: FontWeight.w700)
                      : null,
                ),
                subtitle: Text([
                  DateFormatter.eventTime(notice.createdAt),
                  AppStrings.noticeStatus(notice.status)
                ].whereType<String>().join(' · ')),
                trailing: notice.status == 'SENT'
                    ? IconButton(
                        tooltip: AppStrings.read,
                        onPressed:
                            controller.busy || controller.marking(notice.id)
                                ? null
                                : () => controller.read(notice.id),
                        icon: const Icon(Icons.done))
                    : null,
              )),
        )),
      ])),
    );
  }
}
