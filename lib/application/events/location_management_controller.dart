import '../../domain/models/event_options.dart';
import '../../domain/repositories/event_feature_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../common/paged_controller.dart';
import 'event_state.dart';

class LocationManagementController extends EventState {
  LocationManagementController(this.clanId, this.repository) {
    places = PagedController((page) => repository.places(clanId, page));
  }

  final int clanId;
  final EventFeatureRepository repository;
  late final PagedController<EventPlace> places;
  bool owner = false;

  Future<void> open() => run(() async {
        owner = false;
        owner = await repository.isOwner(clanId);
        if (active && owner) await places.refresh();
      });

  Future<bool> _canWrite() async {
    if (!owner || !active) return false;
    owner = await repository.isOwner(clanId);
    if (!owner && active) error = AppStrings.permissionUnknown;
    return owner && active;
  }

  Future<List<PlaceSuggestion>> suggestions(String value) =>
      repository.suggestions(value);
  Future<PlaceDraft> resolve(String id) => repository.placeSuggestion(id);

  Future<EventPlace?> save(PlaceDraft draft, {EventPlace? original}) async {
    EventPlace? result;
    await run(() async {
      if (!await _canWrite()) return;
      if (original != null && original.clanId != clanId) {
        error = AppStrings.scopeMismatch;
        return;
      }
      result = original == null
          ? await repository.createPlace(clanId, draft)
          : await repository.updatePlace(clanId, original.id, draft);
      if (active) await places.refresh();
    });
    return active ? result : null;
  }

  Future<void> delete(EventPlace item) => run(() async {
        if (!await _canWrite() || item.clanId != clanId) return;
        await repository.deletePlace(clanId, item.id);
        if (active) await places.refresh();
      });

  @override
  void dispose() {
    places.dispose();
    super.dispose();
  }
}
