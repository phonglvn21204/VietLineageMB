import '../../domain/models/event_detail.dart';
import '../../domain/models/event_finance.dart';
import '../../domain/failure.dart';
import '../../domain/repositories/event_finance_repository.dart';
import '../../domain/models/event_options.dart';
import '../../domain/models/event_reminder.dart';
import '../../domain/repositories/event_feature_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import 'event_calendar.dart';
import 'event_state.dart';
import 'reminder_edit_controller.dart';

class EventDetailController extends EventState {
  EventDetailController(this.clanId, this.eventId, this.repository,
      {this.financeRepository});
  final EventFinanceRepository? financeRepository;
  FinancePlan? financePlan;
  String? financeError;
  int _financeReadGeneration = 0;
  final int clanId, eventId;
  final EventFeatureRepository repository;
  EventDetail? event;
  EventPlace? place;
  EventMember? member;
  bool? owner;
  String? ownerError, placeError, reminderError;
  List<EventReminder> reminders = const [];

  Future<void> open() => run(_read);

  Future<void> _read() async {
    event = null;
    financePlan = null;
    financeError = null;
    owner = null;
    place = null;
    member = null;
    reminders = const [];
    changed();
    event = await repository.detail(clanId, eventId);
    if (!active) {
      return;
    }
    ownerError = null;
    try {
      owner = await repository.isOwner(clanId);
    } catch (cause) {
      owner = null;
      ownerError = displayError(cause);
    }
    await _extras();
    if (active && owner == true) managementBlocked = false;
  }

  Future<void> _extras() async {
    final current = event;
    if (current == null || !active) {
      return;
    }
    place = null;
    placeError = null;
    member = null;
    reminderError = null;
    reminders = const [];
    if (current.locationId != null) {
      try {
        place = await repository.place(clanId, current.locationId!);
      } catch (cause) {
        placeError = displayError(cause);
      }
    }
    if (current.memberId != null && active) {
      try {
        member = await repository.member(current);
      } catch (_) {
        // A hidden/missing profile must not be inferred or shown by name.
      }
    }
    if (owner == true && active) {
      try {
        reminders = await repository.reminders(clanId, eventId);
      } catch (cause) {
        reminderError = displayError(cause);
      }
    }
    financePlan = null;
    financeError = null;
    await _readFinance(current);
  }

  Future<void> refreshFinancePlan() async {
    final current = event;
    if (!active || busy || current == null) return;
    await _readFinance(current);
    if (active && identical(current, event)) changed();
  }

  Future<void> _readFinance(EventDetail current) async {
    final finance = financeRepository;
    if (finance == null || !active || !finance.sessionActive) return;
    final generation = ++_financeReadGeneration;
    bool isCurrent() =>
        active &&
        finance.sessionActive &&
        generation == _financeReadGeneration &&
        identical(current, event);
    try {
      final next = await finance.plan();
      if (isCurrent()) {
        financePlan = next;
        financeError = null;
      }
    } on FinancePlanUnavailable {
      if (isCurrent()) {
        // The server masks missing and unauthorized plans identically.
        financePlan = null;
        financeError = null;
      }
    } catch (cause) {
      if (isCurrent()) {
        financePlan = null;
        financeError = displayError(cause);
      }
    }
  }

  Future<void> publish() => run(() async {
        final current = event;
        if (owner != true || current == null || current.status != 'DRAFT') {
          return;
        }
        if (current.startTime == null) {
          error = AppStrings.publishStart;
          return;
        }
        if (current.type == 'MEMORIAL' && current.memberId == null) {
          error = AppStrings.publishMember;
          return;
        }
        if (current.type == 'MEMORIAL' && member?.lifeStatus == 'ALIVE') {
          error = AppStrings.aliveMember;
          return;
        }
        final start = EventCalendar.parse(current.startTime);
        if (start == null ||
            EventCalendar.dayKey(start).compareTo(
                    EventCalendar.dayKey(EventCalendar.vietnamNow())) <
                0) {
          error = AppStrings.publishPast;
          return;
        }
        if (member?.archived == true || member?.visibility == 'RESTRICTED') {
          error = AppStrings.memberPrivate;
          return;
        }
        if (place?.visibility == 'PRIVATE') {
          error = AppStrings.locationPrivate;
          return;
        }
        event = await repository.publish(current);
        if (active) {
          await _extras();
        }
      });

  // After any failed mutation, require a fresh read and confirmation.
  bool managementBlocked = false;

  Future<bool> manage({required bool delete}) async {
    final current = event;
    if (!active ||
        busy ||
        managementBlocked ||
        owner != true ||
        current == null ||
        current.status != (delete ? 'DRAFT' : 'PUBLISHED')) {
      return false;
    }
    var acknowledged = false;
    await run(() async {
      try {
        if (delete) {
          await repository.deleteDraft(current);
        } else {
          final next = await repository.cancelEvent(current);
          if (next.status != 'CANCELLED') {
            throw StateError('Invalid cancellation acknowledgement');
          }
          if (active) event = next;
        }
        acknowledged = true;
      } catch (_) {
        if (active) managementBlocked = true;
        rethrow;
      }
    });
    return active && acknowledged;
  }

  ReminderEditController? editReminder(EventReminder? rule) {
    final current = event;
    if (!active ||
        busy ||
        owner != true ||
        current == null ||
        current.status == 'CANCELLED' ||
        (rule != null && rule.eventId != current.id)) {
      return null;
    }
    return ReminderEditController(repository, current, rule);
  }
}
