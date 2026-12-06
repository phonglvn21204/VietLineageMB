import 'package:flutter/foundation.dart';

import '../../domain/models/family_member_detail.dart';
import '../../domain/repositories/genealogy_repository.dart';
import '../../shared_ui/constants/app_strings.dart';

class MemberSearchController extends ChangeNotifier {
  MemberSearchController(this.treeId, this.repository);

  final int treeId;
  final GenealogyRepository repository;

  final List<MemberSearchItem> _items = <MemberSearchItem>[];
  String _query = '';
  String? _gender;
  String? _lifeStatus;
  int _page = 0;
  bool _last = true;
  bool _loading = false;
  bool _loadingMore = false;
  bool _hasSearched = false;
  bool _disposed = false;
  String? _error;
  int _seq = 0;

  List<MemberSearchItem> get items =>
      List<MemberSearchItem>.unmodifiable(_items);
  String get query => _query;
  String? get gender => _gender;
  String? get lifeStatus => _lifeStatus;
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get hasMore => !_last;
  bool get hasSearched => _hasSearched;
  String? get error => _error;

  Future<void> search({
    String? query,
    String? gender,
    bool updateGender = false,
    String? lifeStatus,
    bool updateLifeStatus = false,
  }) async {
    if (query != null) {
      _query = query;
    }
    if (updateGender) {
      _gender = gender;
    }
    if (updateLifeStatus) {
      _lifeStatus = lifeStatus;
    }
    final token = ++_seq;
    _loading = true;
    _error = null;
    _page = 0;
    _notify();
    try {
      final result = await repository.searchMembers(
        treeId,
        query: _query,
        page: 0,
        gender: _gender,
        lifeStatus: _lifeStatus,
      );
      if (_disposed || token != _seq) {
        return;
      }
      _items
        ..clear()
        ..addAll(result.items);
      _page = result.pageNumber;
      _last = result.last;
      _hasSearched = true;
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

  Future<void> loadMore() async {
    if (_loading || _loadingMore || _last) {
      return;
    }
    final token = _seq;
    _loadingMore = true;
    _notify();
    try {
      final result = await repository.searchMembers(
        treeId,
        query: _query,
        page: _page + 1,
        gender: _gender,
        lifeStatus: _lifeStatus,
      );
      if (_disposed || token != _seq) {
        return;
      }
      _items.addAll(result.items);
      _page = result.pageNumber;
      _last = result.last;
    } catch (err) {
      if (_disposed || token != _seq) {
        return;
      }
      _error = displayError(err);
    } finally {
      if (!_disposed && token == _seq) {
        _loadingMore = false;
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
