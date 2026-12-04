import 'package:flutter/material.dart';
import '../../../application/events/event_inbox_controller.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';

class EventPreferences extends StatelessWidget {
  const EventPreferences({super.key, required this.controller});
  final EventInboxController controller;
  @override
  Widget build(BuildContext context) => ExpansionTile(
        title: const Text(AppStrings.notificationPreferences),
        children: [
          if (controller.preferencesLoading) const LoadingView(),
          if (controller.preferencesError != null)
            ErrorRetryView(
                message: controller.preferencesError!,
                onRetry: controller.loadPreferences),
          for (final preference in controller.preferences)
            SwitchListTile(
                title: Text(AppStrings.eventType(preference.type)),
                value: preference.enabled,
                onChanged: controller.busy || controller.preferencesLoading
                    ? null
                    : (value) => controller.setPreference(preference, value)),
        ],
      );
}
