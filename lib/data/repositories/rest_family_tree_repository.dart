import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../domain/failure.dart';
import '../../domain/models.dart';
import '../../domain/repositories/family_tree_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/family_tree_mapper.dart';
import '../mappers/json_reader.dart';

class RestFamilyTreeRepository implements FamilyTreeRepository {
  RestFamilyTreeRepository(this.api);
  final ApiClient api;

  @override
  Future<PageData<FamilyTree>> trees(int clanId, int page) async {
    final result = decodePage(
      await api.get(ApiEndpoints.trees, query: {...pageQuery(page), 'clanId': clanId}),
      decodeTree,
    );
    if (result.items.any((item) => item.clanId != clanId)) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return result;
  }
}
