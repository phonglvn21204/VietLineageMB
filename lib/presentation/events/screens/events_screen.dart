import 'package:flutter/material.dart';
import '../../../application/common/paged_controller.dart';
import '../../../domain/models/clan_event.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/paged_list.dart';

class EventsScreen extends StatelessWidget {
  const EventsScreen({super.key, required this.controller});
  final PagedController<ClanEvent> controller;
  @override
  Widget build(BuildContext context) => PagedList<ClanEvent>(
    controller: controller, emptyText: AppStrings.noEvents,
    itemBuilder: (_, event) => Card(child: ListTile(
      leading: const Icon(AppAssets.eventIcon), title: Text(event.name),
      subtitle: Text([DateFormatter.eventTime(event.startTime), AppStrings.eventStatus(event.status)]
        .whereType<String>().join(' · ')))),
  );
}
