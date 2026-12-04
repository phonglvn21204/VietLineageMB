import '../../domain/models/event_reminder.dart';
import '../../domain/repositories/event_feature_repository.dart';
import '../common/paged_controller.dart';
import 'event_state.dart';

class EventInboxController extends EventState {
  EventInboxController(this.repository)
    : pages = PagedController<EventNotice>(repository.inbox);
  final EventFeatureRepository repository;
  final PagedController<EventNotice> pages;

  Future<void> open() => pages.start();

  Future<void> read(int id) => run(() async {
    await repository.markRead(id);
    if (active) await pages.refresh();
  });

  @override
  void dispose() { pages.dispose(); super.dispose(); }
}
