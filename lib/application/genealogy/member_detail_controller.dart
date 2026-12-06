import 'package:flutter/foundation.dart';

import '../../domain/models/family_graph.dart';
import '../../domain/models/family_member_detail.dart';
import '../../domain/models/page_data.dart';
import '../../domain/repositories/genealogy_repository.dart';
import '../../shared_ui/constants/app_strings.dart';

class MemberDetailController extends ChangeNotifier {
  MemberDetailController(
    this.clanId,
    this.treeId,
    this.memberId,
    this.repository,
  );

  final int clanId;
  final int treeId;
  final int memberId;
  final GenealogyRepository repository;

  FamilyMemberDetail? _member;
  FamilyGraph? _neighborhood;
  final List<SourceEvidence> _evidence = <SourceEvidence>[];
  int _evidencePage = 0;
  bool _evidenceLast = true;
  bool _loading = false;
  bool _loadingMoreEvidence = false;
  bool _disposed = false;
  String? _error;

  FamilyMemberDetail? get member => _member;
  FamilyGraph? get neighborhood => _neighborhood;
  List<SourceEvidence> get evidence =>
      List<SourceEvidence>.unmodifiable(_evidence);
  bool get hasMoreEvidence => !_evidenceLast;
  bool get loading => _loading;
  bool get loadingMoreEvidence => _loadingMoreEvidence;
  String? get error => _error;

  List<FamilyGraphNode> get parents =>
      _neighborhood?.parentsOf(memberId) ?? const <FamilyGraphNode>[];
  List<FamilyGraphNode> get partners =>
      _neighborhood?.partnersOf(memberId) ?? const <FamilyGraphNode>[];
  List<FamilyGraphNode> get children =>
      _neighborhood?.childrenOf(memberId) ?? const <FamilyGraphNode>[];

  Future<void> open() async {
    _loading = true;
    _error = null;
    _notify();
    try {
      final memberFuture = repository.member(treeId, memberId);
      final graphFuture = repository
          .graph(treeId, focusMemberId: memberId, depth: 1)
          .then<FamilyGraph?>((value) => value)
          .catchError((_) => null);
      final evidenceFuture = repository
          .evidence(treeId, memberId: memberId, page: 0)
          .then<PageData<SourceEvidence>?>((value) => value)
          .catchError((_) => null);

      final loadedMember = await memberFuture;
      final loadedGraph = await graphFuture;
      final loadedEvidence = await evidenceFuture;
      if (_disposed) {
        return;
      }
      _member = loadedMember;
      _neighborhood = loadedGraph;
      _evidence.clear();
      if (loadedEvidence != null) {
        _evidence.addAll(loadedEvidence.items);
        _evidencePage = 0;
        _evidenceLast = loadedEvidence.last;
      } else {
        _evidenceLast = true;
      }
    } catch (err) {
      if (_disposed) {
        return;
      }
      _error = displayError(err);
    } finally {
      if (!_disposed) {
        _loading = false;
        _notify();
      }
    }
  }

  Future<void> loadMoreEvidence() async {
    if (_loadingMoreEvidence || _evidenceLast) {
      return;
    }
    _loadingMoreEvidence = true;
    _notify();
    try {
      final next = await repository.evidence(
        treeId,
        memberId: memberId,
        page: _evidencePage + 1,
      );
      if (_disposed) {
        return;
      }
      _evidence.addAll(next.items);
      _evidencePage += 1;
      _evidenceLast = next.last;
    } catch (_) {
      // Keep already-loaded evidence items intact.
    } finally {
      if (!_disposed) {
        _loadingMoreEvidence = false;
        _notify();
      }
    }
  }

  Future<String?> fetchEvidenceDownloadUrl(int evidenceId) async {
    try {
      final link = await repository.evidenceDownloadUrl(treeId, evidenceId);
      return link.url;
    } catch (_) {
      return null;
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
