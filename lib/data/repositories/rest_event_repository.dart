import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../domain/failure.dart';
import '../../domain/models.dart';
import '../../domain/repositories/event_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/event_mapper.dart';
import '../mappers/json_reader.dart';

class RestEventRepository implements EventRepository {
  RestEventRepository(this.api);
  final ApiClient api;

  @override
  Future<PageData<ClanEvent>> events(int clanId, int page) async {
    final result = decodePage(
      await api.get(ApiEndpoints.events(clanId), query: {...pageQuery(page)}),
      decodeEvent,
    );
    if (result.items.any((item) => item.clanId != clanId)) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return result;
  }
}
