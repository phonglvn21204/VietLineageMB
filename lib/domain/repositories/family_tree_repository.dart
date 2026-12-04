import '../models/family_tree.dart';
import '../models/page_data.dart';

abstract interface class FamilyTreeRepository {
  Future<PageData<FamilyTree>> trees(int clanId, int page);
}
