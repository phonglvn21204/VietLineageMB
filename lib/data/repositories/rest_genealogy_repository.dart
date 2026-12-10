import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../api_client/api_error.dart';
import '../../domain/failure.dart';
import '../../domain/models/branch_graph.dart';
import '../../domain/models/family_graph.dart';
import '../../domain/models/family_member_detail.dart';
import '../../domain/models/family_tree.dart';
import '../../domain/models/page_data.dart';
import '../../domain/repositories/genealogy_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/branch_graph_mapper.dart';
import '../mappers/family_tree_mapper.dart';
import '../mappers/genealogy_mapper.dart';
import '../mappers/json_reader.dart';

class RestGenealogyRepository implements GenealogyRepository {
  RestGenealogyRepository(this._api);

  final ApiClient _api;

  @override
  Future<FamilyTree> tree(int treeId) async {
    return _guard(() async {
      final data = await _api.get(ApiEndpoints.familyTree(treeId));
      final result = decodeTree(jsonObject(data));
      if (result.id != treeId) {
        throw const AppFailure(AppStrings.scopeMismatch);
      }
      return result;
    });
  }

  @override
  Future<FamilyGraph> graph(
    int treeId, {
    int? focusMemberId,
    GraphDirection direction = GraphDirection.family,
    int depth = 3,
    int maxNodes = 500,
    int maxEdges = 1000,
    bool includeArchived = false,
  }) async {
    return _guard(() async {
      final query = <String, dynamic>{
        'direction': direction.apiValue,
        'depth': depth.clamp(0, 20),
        'maxNodes': maxNodes.clamp(1, 1000),
        'maxEdges': maxEdges.clamp(1, 4000),
        'includeArchived': includeArchived,
        if (focusMemberId != null) 'focusMemberId': focusMemberId,
      };
      final data =
          await _api.get(ApiEndpoints.familyTreeGraph(treeId), query: query);
      final result = decodeFamilyGraph(jsonObject(data));
      if (result.treeId != treeId) {
        throw const AppFailure(AppStrings.scopeMismatch);
      }
      return result;
    });
  }

  @override
  Future<BranchGraphSlice> branchOverview(
    int treeId, {
    int? afterRootId,
    int? expectedVersion,
  }) {
    return _readBranchSlice(
      treeId,
      ApiEndpoints.familyTreeBranchOverview(treeId),
      expectedVersion: expectedVersion,
      afterRootId: afterRootId,
    );
  }

  @override
  Future<BranchGraphSlice> branchGraph(
    int treeId,
    int branchId, {
    required int expectedVersion,
  }) {
    return _readBranchSlice(
      treeId,
      ApiEndpoints.familyTreeBranchGraph(treeId, branchId),
      branchId: branchId,
      expectedVersion: expectedVersion,
    );
  }

  Future<BranchGraphSlice> _readBranchSlice(
    int treeId,
    String path, {
    int? branchId,
    int? expectedVersion,
    int? afterRootId,
    BranchMemberKey? memberKey,
    int? afterRelationshipId,
  }) {
    return _guard(() async {
      final query = memberKey != null
          ? <String, dynamic>{
              'kind': memberKey.kind.apiValue,
              'afterRelationshipId': afterRelationshipId,
              'expectedVersion': expectedVersion,
              'limit': 25,
            }
          : <String, dynamic>{
              'depth': 2,
              'maxNodes': 100,
              'maxEdges': 200,
              if (expectedVersion != null) 'expectedVersion': expectedVersion,
              if (afterRootId != null) 'afterRootId': afterRootId,
            };
      final Object? data;
      try {
        data = await _api.get(path, query: query);
      } on ApiError catch (error) {
        switch (error.status) {
          case 409:
            throw const BranchGraphConflict(AppStrings.branchGraphChanged);
          case 401:
          case 403:
          case 404:
            throw BranchGraphAccessFailure(error.message);
          default:
            rethrow;
        }
      }
      final result = decodeBranchGraph(data);
      if (result.graph.treeId != treeId ||
          (memberKey == null && result.branchId != branchId) ||
          (memberKey != null &&
              result.graph.focusMemberId != memberKey.memberId)) {
        throw const BranchGraphAccessFailure(AppStrings.scopeMismatch);
      }
      if (result.expansion?.key != memberKey ||
          result.expansion?.afterRelationshipId != afterRelationshipId) {
        throw const BranchGraphAccessFailure(AppStrings.scopeMismatch);
      }
      if (expectedVersion != null && result.graph.version != expectedVersion) {
        throw const BranchGraphConflict(AppStrings.branchGraphChanged);
      }
      final next = result.nextRootAfterId;
      if (next != null && next <= (afterRootId ?? 0)) {
        throw const AppFailure(AppStrings.unknownError);
      }
      return result;
    });
  }

  @override
  Future<BranchGraphSlice> expandBranchMember(
    int treeId,
    BranchMemberKey key, {
    required int afterRelationshipId,
    required int expectedVersion,
  }) {
    return _readBranchSlice(
      treeId,
      ApiEndpoints.familyTreeBranchMember(treeId, key.memberId),
      expectedVersion: expectedVersion,
      memberKey: key,
      afterRelationshipId: afterRelationshipId,
    );
  }

  @override
  Future<MemberSearchPageData> searchMembers(
    int treeId, {
    String query = '',
    int page = 0,
    int size = 20,
    String? gender,
    String? lifeStatus,
    bool includeArchived = false,
  }) async {
    return _guard(() async {
      final params = <String, dynamic>{
        'page': page,
        'size': size.clamp(1, 100),
        'includeArchived': includeArchived,
        if (query.trim().isNotEmpty) 'q': query.trim(),
        if (gender != null && gender.isNotEmpty) 'gender': gender,
        if (lifeStatus != null && lifeStatus.isNotEmpty)
          'lifeStatus': lifeStatus,
      };
      final data =
          await _api.get(ApiEndpoints.familyTreeSearch(treeId), query: params);
      return decodeMemberSearchPage(jsonObject(data));
    });
  }

  @override
  Future<FamilyMemberDetail> member(int treeId, int memberId) async {
    return _guard(() async {
      final data = await _api.get(ApiEndpoints.familyMember(memberId));
      final detail = decodeMemberDetail(jsonObject(data));
      if (detail.id != memberId || detail.familyTreeId != treeId) {
        throw const AppFailure(AppStrings.scopeMismatch);
      }
      return detail;
    });
  }

  @override
  Future<KinshipResult> kinship(
    int treeId, {
    required int fromMemberId,
    required int toMemberId,
    String? vocabulary,
    String? juniorAddress,
  }) async {
    return _guard(() async {
      final query = <String, dynamic>{
        'fromMemberId': fromMemberId,
        'toMemberId': toMemberId,
        'mode': 'FAMILY',
        if (vocabulary != null && vocabulary.isNotEmpty)
          'kinshipVocabulary': vocabulary,
        if (juniorAddress != null && juniorAddress.isNotEmpty)
          'kinshipJuniorAddress': juniorAddress,
      };
      final data =
          await _api.get(ApiEndpoints.familyTreeKinship(treeId), query: query);
      final result = decodeKinshipResult(jsonObject(data));
      if (result.treeId != treeId) {
        throw const AppFailure(AppStrings.scopeMismatch);
      }
      return result;
    });
  }

  @override
  Future<PageData<SourceEvidence>> evidence(
    int treeId, {
    int? memberId,
    int page = 0,
  }) async {
    return _guard(() async {
      final query = <String, dynamic>{
        ...pageQuery(page),
        if (memberId != null) 'memberId': memberId,
      };
      final data =
          await _api.get(ApiEndpoints.familyTreeEvidence(treeId), query: query);
      return decodePage(data, decodeSourceEvidence);
    });
  }

  @override
  Future<EvidenceDownloadLink> evidenceDownloadUrl(
    int treeId,
    int evidenceId,
  ) async {
    return _guard(() async {
      final data = await _api.get(
        ApiEndpoints.familyTreeEvidenceDownload(treeId, evidenceId),
      );
      return decodeEvidenceDownload(jsonObject(data));
    });
  }

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiError catch (error) {
      throw AppFailure(error.message);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const AppFailure(AppStrings.unknownError);
    }
  }
}
