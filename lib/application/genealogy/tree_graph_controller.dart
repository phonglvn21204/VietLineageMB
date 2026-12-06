import 'package:flutter/foundation.dart';

import '../../domain/genealogy/tree_layout_engine.dart';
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
  }) : _focusMemberId = initialFocusMemberId;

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

  Future<void> open() async {
    final token = ++_seq;
    _loading = true;
    _error = null;
    _notify();
    try {
      final treeFuture = _tree != null
          ? Future<FamilyTree?>.value(_tree)
          : repository
              .tree(treeId)
              .then<FamilyTree?>((value) => value)
              .catchError((_) => null);
      final graphFuture = repository.graph(
        treeId,
        focusMemberId: _focusMemberId,
        direction: _direction,
        depth: _depth,
      );
      final loadedTree = await treeFuture;
      final loadedGraph = await graphFuture;
      if (_disposed || token != _seq) {
        return;
      }
      if (loadedTree != null) {
        _tree = loadedTree;
      }
      _graph = loadedGraph;
      _layout = TreeLayoutEngine.layout(loadedGraph);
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

  Future<void> focusOn(int? memberId) {
    if (_focusMemberId == memberId) {
      return Future<void>.value();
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
