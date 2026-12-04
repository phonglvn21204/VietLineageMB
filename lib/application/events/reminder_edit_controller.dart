import '../../domain/failure.dart';
import '../../domain/models/event_detail.dart';
import '../../domain/models/event_reminder.dart';
import '../../domain/repositories/event_feature_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import 'event_state.dart';

/// One dialog owns its snapshot; reloading never changes the user's input.
class ReminderEditController extends EventState {
  ReminderEditController(
      this.repository, EventDetail event, EventReminder? rule)
      : _event = event,
        _rule = rule;

  final EventFeatureRepository repository;
  EventDetail _event;
  EventReminder? _rule;
  bool conflict = false;
  bool blocked = false;
  bool requiresConfirmation = false;

  bool get canSave => active && !busy && !conflict && !blocked;

  Future<void> reload() => run(() async {
        if (!conflict || blocked) return;
        try {
          final latest = await repository
              .reloadReminder(_event.clanId, _event.id, ruleId: _rule?.id);
          if (!active) return;
          _event = latest.event;
          _rule = latest.rule;
          conflict = false;
          requiresConfirmation = true;
          error = AppStrings.reminderReview;
        } on ReminderWriteBlocked catch (failure) {
          blocked = true;
          error = failure.message;
        }
      });

  Future<bool> save(String name, int minutes, bool enabled,
      {bool confirmed = false}) async {
    if (!canSave || (requiresConfirmation && !confirmed)) return false;
    var saved = false;
    await run(() async {
      if (name.trim().isEmpty ||
          name.length > 255 ||
          minutes < 0 ||
          minutes > 43200) {
        error = AppStrings.reminderInvalid;
        return;
      }
      try {
        await repository.saveReminder(_event, name, minutes, enabled,
            original: _rule);
        saved = true;
      } on ReminderRuleVersionConflict catch (failure) {
        conflict = true;
        error = failure.message;
      } on EventVersionConflict catch (failure) {
        conflict = true;
        error = failure.message;
      } on ReminderWriteBlocked catch (failure) {
        blocked = true;
        error = failure.message;
      }
    });
    return active && saved;
  }
}
