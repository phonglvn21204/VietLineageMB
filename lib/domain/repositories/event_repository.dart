import '../models/clan_event.dart';
import '../models/page_data.dart';

abstract interface class EventRepository {
  Future<PageData<ClanEvent>> events(int clanId, int page);
}
