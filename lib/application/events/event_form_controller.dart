import '../../domain/models/event_detail.dart';
import '../../domain/failure.dart';
import '../../domain/models/event_options.dart';
import '../../domain/models/page_data.dart';
import '../../domain/repositories/event_feature_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import 'event_calendar.dart';
import 'event_state.dart';

enum EventFormField { name, member, start, end, place }

class EventFormController extends EventState {
  EventFormController(this.clanId, this.repository, {this.eventId});
  final int clanId;
  final int? eventId;
  final EventFeatureRepository repository;
  EventDetail? original;
  bool ready = false;
  bool owner = false;
  String name = '', description = '', type = 'MEMORIAL';
  DateTime? start, end;
  EventOption? member, responsible, place;
  AnniversaryPreview? preview;
  bool dirty = false;
  bool publishFailed = false;
  bool versionConflict = false;
  bool reviewRequired = false;

  Future<void> open() => run(() async {
        owner = await repository.isOwner(clanId);
        if (!owner) {
          error = AppStrings.forbidden;
          return;
        }
        if (eventId != null) {
          final event = await repository.detail(clanId, eventId!);
          if (!active) return;
          if (event.status == 'CANCELLED') {
            error = AppStrings.forbidden;
            return;
          }
          original = event;
          name = event.name;
          description = event.description ?? '';
          type = event.type;
          start = EventCalendar.parse(event.startTime);
          end = EventCalendar.parse(event.endTime);
          if (event.memberId != null) {
            try {
              member = await repository.member(event);
            } catch (_) {
              member = EventOption(
                  event.memberId!, AppStrings.optionId(event.memberId!));
            }
          }
          if (event.responsibleUserId != null) {
            responsible = EventOption(
                event.responsibleUserId!,
                event.responsibleName ??
                    AppStrings.optionId(event.responsibleUserId!));
          }
          if (event.locationId != null) {
            try {
              place = await repository.place(clanId, event.locationId!);
            } catch (_) {
              place = EventOption(
                  event.locationId!, AppStrings.optionId(event.locationId!));
            }
          }
        }
        if (active) ready = true;
      });

  void edit({String? nextName, String? nextDescription, String? nextType}) {
    if (nextName != null) name = nextName;
    if (nextDescription != null) description = nextDescription;
    if (nextType != null) type = nextType;
    dirty = true;
    changed();
  }

  void setDate(DateTime? value, {required bool isEnd}) {
    if (isEnd) {
      end = value;
    } else {
      start = value;
      preview = null;
    }
    dirty = true;
    changed();
  }

  void setMember(EventOption? value) {
    member = value;
    preview = null;
    dirty = true;
    changed();
  }

  void setResponsible(EventOption? value) {
    responsible = value;
    dirty = true;
    changed();
  }

  void setPlace(EventOption? value) {
    place = value;
    dirty = true;
    changed();
  }

  Future<PageData<EventMember>> members(String query, int page) async {
    final result = await repository.members(clanId, query, page);
    return PageData(
        result.items
            .where((m) =>
                !m.archived && (type != 'MEMORIAL' || m.lifeStatus != 'ALIVE'))
            .toList(),
        last: result.last);
  }

  Future<PageData<EventOption>> responsibles(int page) =>
      repository.responsible(clanId, page);
  Future<PageData<EventPlace>> places(int page) =>
      repository.places(clanId, page);
  Future<List<PlaceSuggestion>> suggestions(String query) =>
      repository.suggestions(query);
  Future<PlaceDraft> resolvePlace(String id) => repository.placeSuggestion(id);

  Future<EventPlace?> createPlace(PlaceDraft draft) async {
    EventPlace? saved;
    await run(() async {
      if (!owner) return;
      saved = await repository.createPlace(clanId, draft);
      if (active) setPlace(saved);
    });
    return saved;
  }

  Future<void> loadAnniversary() => run(() async {
        final selected = member;
        if (selected == null) return;
        final year = start?.year ?? EventCalendar.vietnamNow().year;
        if (year < 1900 || year > 2098) {
          error = AppStrings.anniversaryUnavailable;
          return;
        }
        preview = await repository.anniversary(clanId, selected.id, year);
      });

  void chooseAnniversary(String date) {
    final old = start;
    final value = EventCalendar.parse('${date}T08:00:00');
    if (value != null) {
      setDate(
          DateTime.utc(value.year, value.month, value.day, old?.hour ?? 8,
              old?.minute ?? 0),
          isEnd: false);
    }
  }

  Map<EventFormField, String> validationErrors(bool publishing) {
    final errors = <EventFormField, String>{};
    if (name.trim().isEmpty ||
        name.trim().length > 255 ||
        RegExp(r'[\x00-\x1f\x7f-\x9f]').hasMatch(name)) {
      errors[EventFormField.name] = AppStrings.invalidEventName;
    }
    final selected = member;
    if (type == 'MEMORIAL' &&
        selected is EventMember &&
        selected.lifeStatus == 'ALIVE') {
      errors[EventFormField.member] = AppStrings.aliveMember;
    }
    if (publishing || original?.status == 'PUBLISHED') {
      if (type == 'MEMORIAL' && member == null) {
        errors[EventFormField.member] = AppStrings.publishMember;
      }
      if (selected is EventMember &&
          (selected.archived || selected.visibility == 'RESTRICTED')) {
        errors.putIfAbsent(
            EventFormField.member, () => AppStrings.memberPrivate);
      }
      if (start == null) {
        errors[EventFormField.start] = AppStrings.publishStart;
      } else if (publishing &&
          EventCalendar.dayKey(start!)
                  .compareTo(EventCalendar.dayKey(EventCalendar.vietnamNow())) <
              0) {
        errors[EventFormField.start] = AppStrings.publishPast;
      }
    }
    if (end != null && (start == null || !end!.isAfter(start!))) {
      errors[EventFormField.end] = AppStrings.invalidEnd;
    }
    if (publishing || original?.status == 'PUBLISHED') {
      final selectedPlace = place;
      if (selectedPlace is EventPlace &&
          selectedPlace.visibility == 'PRIVATE') {
        errors[EventFormField.place] = AppStrings.locationPrivate;
      }
    }
    return errors;
  }

  String? validate(bool publishing) {
    final errors = validationErrors(publishing);
    for (final field in EventFormField.values) {
      if (errors.containsKey(field)) return errors[field];
    }
    return null;
  }

  EventOption? _option(int? id, [String? label]) =>
      id == null ? null : EventOption(id, label ?? AppStrings.optionId(id));

  /// Keep only fields changed against the original snapshot. Other fields follow the latest BE version.
  /// Never automatically send another mutation; user reviews merged draft first.
  Future<void> reloadLatest() => run(() async {
        final base = original;
        if (base == null || !versionConflict) return;
        final latest = await repository.detail(clanId, base.id);
        if (!active) return;
        if (latest.status == 'CANCELLED') {
          error = AppStrings.forbidden;
          return;
        }
        if (name == base.name) name = latest.name;
        if (description == (base.description ?? '')) {
          description = latest.description ?? '';
        }
        if (type == base.type) type = latest.type;
        if (start == EventCalendar.parse(base.startTime)) {
          start = EventCalendar.parse(latest.startTime);
        }
        if (end == EventCalendar.parse(base.endTime)) {
          end = EventCalendar.parse(latest.endTime);
        }
        if (member?.id == base.memberId) {
          member = _option(latest.memberId);
          if (latest.memberId != null) {
            try {
              member = await repository.member(latest);
            } catch (_) {}
          }
        }
        if (responsible?.id == base.responsibleUserId) {
          responsible =
              _option(latest.responsibleUserId, latest.responsibleName);
        }
        if (place?.id == base.locationId) {
          place = _option(latest.locationId);
          if (latest.locationId != null) {
            try {
              place = await repository.place(clanId, latest.locationId!);
            } catch (_) {}
          }
        }
        if (!active) return;
        original = latest;
        versionConflict = false;
        reviewRequired = true;
        dirty = true;
        preview = null;
        error = AppStrings.reviewRebased;
      });

  Future<EventDetail?> submit(
      {required bool publishing, bool confirmedReview = false}) async {
    EventDetail? complete;
    await run(() async {
      if (!owner ||
          !ready ||
          versionConflict ||
          (reviewRequired && !confirmedReview)) {
        return;
      }
      final invalid = validate(publishing);
      if (invalid != null) {
        error = invalid;
        return;
      }
      final EventDetail saved;
      try {
        saved = original != null && !dirty
            ? original!
            : await repository.save(
                clanId,
                EventInput(
                    name: name,
                    description:
                        description.trim().isEmpty ? null : description.trim(),
                    type: type,
                    startTime:
                        start == null ? null : EventCalendar.wire(start!),
                    endTime: end == null ? null : EventCalendar.wire(end!),
                    memberId: member?.id,
                    responsibleUserId: responsible?.id,
                    locationId: place?.id),
                original: original);
      } on EventVersionConflict {
        versionConflict = true;
        error = AppStrings.conflictReload;
        return;
      }
      if (!active) return;
      original = saved;
      reviewRequired = false;
      dirty = false;
      publishFailed = false;
      if (publishing && saved.status == 'DRAFT') {
        try {
          original = await repository.publish(saved);
        } catch (cause) {
          publishFailed = true;
          versionConflict = cause is EventVersionConflict;
          error = '${AppStrings.publishPartial}\n${displayError(cause)}';
          return;
        }
      }
      complete = original;
    });
    return complete;
  }
}
