import 'package:flutter/material.dart';
import '../../../application/events/event_calendar.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';

class EventDateField extends StatelessWidget {
  const EventDateField(
      {super.key,
      required this.label,
      required this.value,
      required this.onChanged,
      required this.enabled,
      this.error,
      this.initialValue,
      this.alwaysUse24HourFormat = false});
  final String label;
  final String? error;
  final DateTime? value, initialValue;
  final bool alwaysUse24HourFormat;
  final ValueChanged<DateTime?> onChanged;
  final bool enabled;

  Future<void> _pick(BuildContext context) async {
    final current = value ?? initialValue ?? EventCalendar.vietnamNow();
    final first = DateTime(1900);
    final last = DateTime(2098, 12, 31);
    final candidate = DateTime(current.year, current.month, current.day);
    final initial = candidate.isBefore(first)
        ? first
        : candidate.isAfter(last)
            ? last
            : candidate;
    final date = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: first,
        lastDate: last);
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
        builder: alwaysUse24HourFormat
            ? (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(alwaysUse24HourFormat: true),
                  child: child!,
                )
            : null);
    if (time == null || !context.mounted) return;
    onChanged(
        DateTime.utc(date.year, date.month, date.day, time.hour, time.minute));
  }

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value == null
                ? AppStrings.notScheduled
                : DateFormatter.eventTime(EventCalendar.wire(value!)) ??
                    AppStrings.notScheduled),
            if (error != null)
              Semantics(
                liveRegion: true,
                child: Text(error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
          ],
        ),
        onTap: enabled ? () => _pick(context) : null,
        leading: const Icon(Icons.calendar_month_outlined),
        trailing: value == null
            ? null
            : IconButton(
                tooltip: AppStrings.clear,
                onPressed: enabled ? () => onChanged(null) : null,
                icon: const Icon(Icons.clear)),
      );
}
