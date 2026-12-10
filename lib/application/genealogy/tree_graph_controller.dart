import 'package:flutter/foundation.dart';

import '../../domain/failure.dart';
import '../../domain/genealogy/branch_graph_projection.dart';
import '../../domain/genealogy/tree_layout_engine.dart';
import '../../domain/models/branch_graph.dart';
import '../../domain/models/family_graph.dart';
import '../../domain/models/family_tree.dart';
import '../../domain/repositories/genealogy_repository.dart';
import '../../shared_ui/constants/app_strings.dart';

class TreeGraphController extends ChangeNotifier {
  TreeGraphController(
    this.clanId,
    this.treeId,
    this.repository, {
    int? initialFocusMemberId,
  })  : _focusMemberId = initialFocusMemberId,
        _branchMode = initialFocusMemberId == null;

  final int clanId;
  final int treeId;
  final GenealogyRepository repository;

  FamilyTree? _tree;
  FamilyGraph? _graph;
  TreeLayoutResult? _layout;
  bool _loading = false;
  bool _disposed = false;
  String? _error;
  int? _focusMemberId;
  GraphDirection _direction = GraphDirection.family;
  int _depth = 3;
  bool _diagramMode = true;
  bool _branchMode;
  bool _branchBusy = false;
  int? _branchAnchorMemberId;
  String? _branchError;
  final _rootSlices = <BranchGraphSlice>[];
  final _branchSlices = <int, BranchGraphSlice>{};
  final _memberPages = <BranchMemberKey, MemberGraphPages>{};
  BranchGraphProjection? _branchView;
  List<FamilyBranchMarker> _markers = const [];
  int? _nextRootAfterId;
  int _seq = 0;

  FamilyTree? get tree => _tree;
  FamilyGraph? get graph => _graph;
  TreeLayoutResult? get layout => _layout;
  bool get loading => _loading;
  String? get error => _error;
  int? get focusMemberId => _focusMemberId;

  /// The backend applies direction and depth only around a centre member;
  /// without one it returns the whole tree.
  bool get canScope => _focusMemberId != null;
  GraphDirection get direction => _direction;
  int get depth => _depth;
  bool get diagramMode => _diagramMode;
  bool get branchMode => _branchMode;
  bool get branchBusy => _branchBusy;
  int? get branchAnchorMemberId => _branchAnchorMemberId;
  String? get branchError => _branchError;
  List<FamilyBranchMarker> get branchMarkers => _markers;
  bool get hasMoreBranchRoots => _nextRootAfterId != null;
  bool isBranchOpen(int id) => _branchSlices.containsKey(id);

  bool canExpandMember(int memberId, BranchExpansionKind kind) {
    if (_loading || _branchBusy) return false;
    if (kind == BranchExpansionKind.children &&
        _markers.any((marker) =>
            marker.rootMemberId == memberId &&
            marker.expandable &&
            !isBranchOpen(marker.id))) {
      return false;
    }
    return _branchView?.continuations
            .containsKey((memberId: memberId, kind: kind)) ??
        false;
  }

  Future<void> open() async {
    final token = ++_seq;
    _loading = true;
    _error = null;
    _branchError = null;
    if (_branchMode) _clearGraph();
    _notify();
    try {
      final treeFuture = _tree != null
          ? Future<FamilyTree?>.value(_tree)
          : repository
              .tree(treeId)
              .then<FamilyTree?>((value) => value)
              .catchError((_) => null);
      final overview =
          _branchMode ? await repository.branchOverview(treeId) : null;
      final loadedGraph = overview?.graph ??
          await repository.graph(
            treeId,
            focusMemberId: _focusMemberId,
            direction: _direction,
            depth: _depth,
          );
      final loadedTree = await treeFuture;
      if (_disposed || token != _seq) {
        return;
      }
      if (loadedTree != null) {
        if (loadedTree.clanId != clanId) {
          _clearGraph();
          throw const BranchGraphAccessFailure(AppStrings.scopeMismatch);
        }
        _tree = loadedTree;
      }
      if (overview != null) {
        _rootSlices.add(overview);
        _nextRootAfterId = overview.nextRootAfterId;
        _projectBranches();
      } else {
        _graph = loadedGraph;
        _layout = TreeLayoutEngine.layout(loadedGraph);
      }
      _error = null;
    } catch (err) {
      if (_disposed || token != _seq) {
        return;
      }
      _error = displayError(err);
    } finally {
      if (!_disposed && token == _seq) {
        _loading = false;
        _notify();
      }
    }
  }

  Future<void> refresh() => open();

  Future<void> setBranchMode(bool next) async {
    if (_branchMode == next) return;
    _branchMode = next;
    if (next) {
      _focusMemberId = null;
      _direction = GraphDirection.family;
    }
    _clearGraph();
    await open();
  }

  Future<void> toggleBranch(FamilyBranchMarker marker) async {
    if (_loading || _branchBusy || !_markers.contains(marker)) return;
    if (_branchSlices.remove(marker.id) != null) {
      _branchAnchorMemberId = marker.rootMemberId;
      _projectBranches();
      _notify();
      return;
    }
    if (!marker.expandable || _graph == null) return;
    final version = _graph!.version;
    await _extendBranches(
      () => repository.branchGraph(treeId, marker.id, expectedVersion: version),
      (slice) {
        _branchSlices[marker.id] = slice;
        _branchAnchorMemberId = marker.rootMemberId;
      },
    );
  }

  Future<void> loadMoreBranchRoots() async {
    final cursor = _nextRootAfterId;
    final graph = _graph;
    if (_loading || _branchBusy || cursor == null || graph == null) return;
    await _extendBranches(
      () => repository.branchOverview(
        treeId,
        afterRootId: cursor,
        expectedVersion: graph.version,
      ),
      (slice) {
        _rootSlices.add(slice);
        _nextRootAfterId = slice.nextRootAfterId;
      },
    );
  }

  Future<void> expandBranchMember(
      int memberId, BranchExpansionKind kind) async {
    final key = (memberId: memberId, kind: kind);
    final view = _branchView;
    final cursor = view?.continuations[key];
    if (view == null || cursor == null || !canExpandMember(memberId, kind)) {
      return;
    }
    final previous = _memberPages[key];
    final owner =
        previous != null ? previous.branchId : _memberPageOwner(view, memberId);
    await _extendBranches(
      () => repository.expandBranchMember(
        treeId,
        key,
        afterRelationshipId: cursor,
        expectedVersion: view.graph.version,
      ),
      (slice) => _memberPages[key] = (
        branchId: owner,
        pages: [...?previous?.pages, slice],
      ),
    );
  }

  int? _memberPageOwner(BranchGraphProjection view, int memberId) {
    for (final marker in view.markers) {
      if (marker.rootMemberId == memberId && isBranchOpen(marker.id)) {
        return marker.id;
      }
    }
    return view.memberSources[memberId];
  }

  Future<void> _extendBranches(
    Future<BranchGraphSlice> Function() fetch,
    void Function(BranchGraphSlice) accept,
  ) async {
    final token = _seq;
    _branchBusy = true;
    _branchError = null;
    _notify();
    try {
      final result = await fetch();
      if (_disposed || token != _seq) return;
      accept(result);
      _projectBranches();
    } on BranchGraphConflict catch (error) {
      if (_disposed || token != _seq) return;
      await open();
      if (!_disposed && token + 1 == _seq && _graph != null) {
        _branchError = error.message;
        _notify();
      }
    } on BranchGraphAccessFailure catch (error) {
      if (_disposed || token != _seq) return;
      _clearGraph();
      _error = error.message;
    } catch (error) {
      if (_disposed || token != _seq) return;
      _branchError = displayError(error);
    } finally {
      if (!_disposed && token == _seq) {
        _branchBusy = false;
        _notify();
      }
    }
  }

  void _projectBranches() {
    final view =
        BranchGraphProjection(_rootSlices, _branchSlices, _memberPages);
    _branchSlices.removeWhere((id, _) => !view.openBranchIds.contains(id));
    _memberPages
        .removeWhere((key, _) => !view.visibleMemberPages.contains(key));
    _branchView = view;
    _markers = view.markers;
    _graph = view.graph;
    _layout = TreeLayoutEngine.layout(view.graph);
  }

  void _clearGraph() {
    _graph = null;
    _layout = null;
    _rootSlices.clear();
    _branchSlices.clear();
    _memberPages.clear();
    _branchView = null;
    _markers = const [];
    _nextRootAfterId = null;
    _branchBusy = false;
    _branchAnchorMemberId = null;
  }

  Future<void> focusOn(int? memberId) {
    if (_focusMemberId == memberId) {
      return Future<void>.value();
    }
    if (_branchMode) {
      _branchMode = false;
      _clearGraph();
    }
    _focusMemberId = memberId;
    if (memberId == null) {
      // Ancestors/descendants mean nothing without a centre member.
      _direction = GraphDirection.family;
    }
    return open();
  }

  Future<void> setDirection(GraphDirection next) {
    if (_direction == next) {
      return Future<void>.value();
    }
    _direction = next;
    return open();
  }

  Future<void> setDepth(int next) {
    if (_depth == next) {
      return Future<void>.value();
    }
    _depth = next;
    return open();
  }

  void setDiagramMode(bool diagram) {
    if (_diagramMode == diagram) {
      return;
    }
    _diagramMode = diagram;
    _notify();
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
