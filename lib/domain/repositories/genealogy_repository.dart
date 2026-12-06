import '../models/family_graph.dart';
import '../models/family_member_detail.dart';
import '../models/family_tree.dart';
import '../models/page_data.dart';

abstract interface class GenealogyRepository {
  Future<FamilyTree> tree(int treeId);

  Future<FamilyGraph> graph(
    int treeId, {
    int? focusMemberId,
    GraphDirection direction = GraphDirection.family,
    int depth = 3,
    int maxNodes = 500,
    int maxEdges = 1000,
    bool includeArchived = false,
  });

  Future<MemberSearchPageData> searchMembers(
    int treeId, {
    String query = '',
    int page = 0,
    int size = 20,
    String? gender,
    String? lifeStatus,
    bool includeArchived = false,
  });

  Future<FamilyMemberDetail> member(int treeId, int memberId);

  Future<KinshipResult> kinship(
    int treeId, {
    required int fromMemberId,
    required int toMemberId,
    String? vocabulary,
    String? juniorAddress,
  });

  Future<PageData<SourceEvidence>> evidence(
    int treeId, {
    int? memberId,
    int page = 0,
  });

  Future<EvidenceDownloadLink> evidenceDownloadUrl(int treeId, int evidenceId);
}
