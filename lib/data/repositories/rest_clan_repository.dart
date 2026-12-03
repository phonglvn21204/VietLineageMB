import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../domain/failure.dart';
import '../../domain/models.dart';
import '../../domain/repositories/clan_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/clan_mapper.dart';
import '../mappers/json_reader.dart';

class RestClanRepository implements ClanRepository {
  RestClanRepository(this.api);
  final ApiClient api;

  @override
  Future<PageData<Clan>> clans(int page) async => decodePage(
    await api.get(ApiEndpoints.clans, query: pageQuery(page)),
    decodeClan,
  );

  @override
  Future<Clan> clan(int id) async {
    final clan = decodeClan(jsonObject(await api.get(ApiEndpoints.clan(id))));
    if (clan.id != id) throw const AppFailure(AppStrings.scopeMismatch);
    return clan;
  }
}
