import 'package:flutter/foundation.dart';

import '../../domain/models/family_graph.dart';
import '../../domain/models/family_member_detail.dart';
import '../../domain/repositories/genealogy_repository.dart';
import '../../shared_ui/constants/app_strings.dart';

class KinshipController extends ChangeNotifier {
  KinshipController(
    this.treeId,
    this.repository, {
    this.initialFromMemberId,
  });

  final int treeId;
  final GenealogyRepository repository;
  final int? initialFromMemberId;

  List<FamilyGraphNode> _members = const <FamilyGraphNode>[];
  FamilyGraphNode? _personA;
  FamilyGraphNode? _personB;
  String _vocabulary = 'NORTHERN';
  String _juniorAddress = 'CHAU';
  KinshipResult? _result;
  bool _loadingMembers = false;
  bool _loadingKinship = false;
  bool _disposed = false;
  String? _error;

  List<FamilyGraphNode> get members => _members;
  FamilyGraphNode? get personA => _personA;
  FamilyGraphNode? get personB => _personB;
  String get vocabulary => _vocabulary;
  String get juniorAddress => _juniorAddress;
  KinshipResult? get result => _result;
  bool get loadingMembers => _loadingMembers;
  bool get loadingKinship => _loadingKinship;
  String? get error => _error;

  Future<void> open() async {
    _loadingMembers = true;
    _error = null;
    _notify();
    try {
      final graph = await repository.graph(treeId, depth: 8, maxNodes: 500);
      if (_disposed) {
        return;
      }
      _members = graph.nodes;
      if (initialFromMemberId != null) {
        _personA = graph.nodeById(initialFromMemberId!);
      }
    } catch (err) {
      if (_disposed) {
        return;
      }
      _error = displayError(err);
    } finally {
      if (!_disposed) {
        _loadingMembers = false;
        _notify();
      }
    }
  }

  void selectPersonA(FamilyGraphNode member) {
    _personA = member;
    _error = null;
    _result = null;
    _notify();
  }

  void selectPersonB(FamilyGraphNode member) {
    _personB = member;
    _error = null;
    _result = null;
    _notify();
  }

  void swap() {
    final prevA = _personA;
    _personA = _personB;
    _personB = prevA;
    _error = null;
    _result = null;
    _notify();
  }

  void setVocabulary(String value) {
    if (_vocabulary == value) {
      return;
    }
    _vocabulary = value;
    _notify();
  }

  void setJuniorAddress(String value) {
    if (_juniorAddress == value) {
      return;
    }
    _juniorAddress = value;
    _notify();
  }

  Future<void> lookup() async {
    if (_loadingKinship) {
      return;
    }
    if (_personA == null || _personB == null) {
      _error = AppStrings.kinshipNeedBoth;
      _notify();
      return;
    }
    if (_personA!.id == _personB!.id) {
      _error = AppStrings.kinshipSamePerson;
      _notify();
      return;
    }
    _loadingKinship = true;
    _error = null;
    _notify();
    try {
      final response = await repository.kinship(
        treeId,
        fromMemberId: _personA!.id,
        toMemberId: _personB!.id,
        vocabulary: _vocabulary,
        juniorAddress: _juniorAddress,
      );
      if (_disposed) {
        return;
      }
      _result = response;
    } catch (err) {
      if (_disposed) {
        return;
      }
      _error = displayError(err);
    } finally {
      if (!_disposed) {
        _loadingKinship = false;
        _notify();
      }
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
