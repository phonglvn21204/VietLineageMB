import 'package:flutter/material.dart';
import '../../../domain/models/event_detail.dart';
import '../../../domain/models/event_calendar.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';

class EventCard extends StatelessWidget {
  const EventCard(
      {super.key, required this.event, required this.onTap, this.placeName});
  final EventDetail event;
  final VoidCallback onTap;
  final String? placeName;

  @override
  Widget build(BuildContext context) => Card(
          child: ListTile(
        leading: CircleAvatar(
            child: Icon(event.type == 'MEMORIAL'
                ? Icons.local_florist_outlined
                : Icons.event_outlined)),
        title: Text(event.name, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text([
          AppStrings.eventType(event.type),
          DateFormatter.eventTime(event.startTime) ?? AppStrings.notScheduled,
          AppStrings.eventStatus(EventCalendar.phase(event)),
          if (placeName != null) placeName!,
        ].join(' · ')),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ));
}
