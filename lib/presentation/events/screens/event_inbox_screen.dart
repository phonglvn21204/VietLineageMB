import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../application/events/event_inbox_controller.dart';
import '../../../domain/models/event_reminder.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/paged_list.dart';

class EventInboxScreen extends StatelessWidget {
  const EventInboxScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final controller = context.watch<EventInboxController>();
    return Scaffold(appBar: AppBar(title: const Text(AppStrings.inbox)),
      body: SafeArea(child: Column(children: [
        if (controller.error != null)
          Text(controller.error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        Expanded(child: PagedList<EventNotice>(
          controller: controller.pages, emptyText: AppStrings.noNotices,
          itemBuilder: (context, notice) => Card(child: ListTile(
            leading: Icon(notice.status == 'READ' ? Icons.mark_email_read_outlined : Icons.notifications_outlined),
            title: Text(notice.title.trim() == 'Event reminder' ? AppStrings.genericReminder : notice.title),
            subtitle: Text([DateFormatter.eventTime(notice.createdAt), AppStrings.noticeStatus(notice.status)]
              .whereType<String>().join(' · ')),
            trailing: notice.status == 'SENT' ? IconButton(
              tooltip: AppStrings.read, onPressed: controller.busy ? null : () => controller.read(notice.id),
              icon: const Icon(Icons.done)) : null,
          )),
        )),
      ])),
    );
  }
}
