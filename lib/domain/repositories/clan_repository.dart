import '../models/clan.dart';
import '../models/page_data.dart';

abstract interface class ClanRepository {
  Future<PageData<Clan>> clans(int page);
  Future<Clan> clan(int id);
}
