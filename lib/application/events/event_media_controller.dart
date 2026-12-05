import 'package:flutter/foundation.dart';
import '../../domain/failure.dart';
import '../../domain/models/event_detail.dart';
import '../../domain/models/event_media.dart';
import '../../domain/models/private_photo.dart';
import '../../domain/repositories/event_feature_repository.dart';
import '../../domain/repositories/event_media_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../common/paged_controller.dart';

class EventMediaController extends ChangeNotifier {
  EventMediaController(this.clanId, this.eventId, this.events, this.repository)
      : pages = PagedController(repository.list);
  final int clanId, eventId;
  final EventFeatureRepository events;
  final EventMediaRepository repository;
  final PagedController<EventMedia> pages;
  bool busy = false, owner = false, _disposed = false, blocked = false;
  String? error;
  EventDetail? event;
  PrivatePhoto? _photo;
  EventMediaTicket? _ticket;
  bool _uploaded = false;
  EventMedia? detached;
  bool get active => !_disposed && repository.sessionActive;
  bool get canWrite =>
      active &&
      owner &&
      event != null &&
      event!.status != 'CANCELLED' &&
      !busy &&
      !blocked;
  bool get canRetry => active && owner && !busy && _ticket != null;
  void _notify() {
    if (active) notifyListeners();
  }

  Future<void> _read() async {
    owner = false;
    event = null;
    final result = await events.detail(clanId, eventId);
    if (!active) return;
    final allowed = await events.isOwner(clanId);
    if (!active) return;
    event = result;
    owner = allowed;
    await pages.refresh();
  }

  Future<void> open() async {
    if (!active || busy || _ticket != null) return;
    busy = true;
    error = null;
    _notify();
    try {
      await _read();
      blocked = pages.error != null;
    } catch (cause) {
      if (active) error = displayError(cause);
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> add(PrivatePhoto photo) async {
    if (!canWrite || _ticket != null) return;
    _photo = photo;
    _uploaded = false;
    await _send();
  }

  Future<void> retry() async {
    if (canRetry) await _send();
  }

  Future<void> _send() async {
    final photo = _photo;
    if (photo == null || busy) return;
    busy = true;
    error = null;
    _notify();
    try {
      _ticket ??= await repository.reserve(event!.version, photo);
      if (!active) return;
      if (!_uploaded) {
        await repository.upload(_ticket!, photo);
        _uploaded = true;
      }
      if (!active) return;
      await repository.finalize(_ticket!);
      _ticket = null;
      _photo = null;
      _uploaded = false;
      await _read();
      blocked = pages.error != null;
    } catch (cause) {
      if (active) {
        error = displayError(cause);
        blocked = true;
      }
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> change(EventMedia item, {required bool attach}) async {
    if (!canWrite || _ticket != null) return;
    busy = true;
    error = null;
    _notify();
    try {
      if (attach) {
        await repository.attach(item.id, event!.version);
        detached = null;
      } else {
        await repository.detach(item.id, event!.version);
        detached = item;
      }
      await _read();
      blocked = pages.error != null;
    } catch (cause) {
      if (active) {
        error = displayError(cause);
        blocked = true;
      }
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<Uri> download(int id) async {
    if (!active || event == null) throw const AppFailure(AppStrings.forbidden);
    return repository.download(id);
  }

  @override
  void dispose() {
    _disposed = true;
    pages.dispose();
    _photo = null;
    _ticket = null;
    super.dispose();
  }
}
