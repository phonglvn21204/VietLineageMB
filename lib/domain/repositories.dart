import 'models.dart';

abstract interface class AuthRepository {
  Future<Account?> restore();
  Future<Account> login(String email, String password);
  Future<void> logout();
}

abstract interface class WorkspaceRepository {
  Future<PageData<Clan>> clans(int page);
  Future<Clan> clan(int id);
  Future<PageData<FamilyTree>> trees(int clanId, int page);
  Future<PageData<ClanEvent>> events(int clanId, int page);
}
