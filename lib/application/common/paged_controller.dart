import 'package:flutter/foundation.dart';
import '../../domain/models/page_data.dart';
import '../../shared_ui/constants/app_strings.dart';

/// Owns paging state, guards stale responses, and never calls API from build().
class PagedController<T> extends ChangeNotifier {
  PagedController(this._fetch, {this.identity});
  final Future<PageData<T>> Function(int page) _fetch;
  final Object Function(T item)? identity;
  final List<T> _items = [];
  int _nextPage = 0;
  int _generation = 0;
  bool _loading = false;
  bool _last = false;
  bool _started = false;
  bool _disposed = false;
  String? _error;

  List<T> get items => List<T>.unmodifiable(_items);
  bool get loading => _loading;
  bool get last => _last;
  String? get error => _error;

  Future<void> start() async {
    if (!_started) await refresh();
  }

  Future<void> refresh() => _load(reset: true);
  Future<void> loadNext() => _load();

  bool replaceFirst(bool Function(T item) matches, T Function(T item) replace) {
    if (_disposed) return false;
    final index = _items.indexWhere(matches);
    if (index < 0) return false;
    _items[index] = replace(_items[index]);
    notifyListeners();
    return true;
  }

  Future<void> _load({bool reset = false}) async {
    if (_disposed || (!reset && (_loading || _last))) return;
    _started = true;
    final generation = ++_generation;
    _loading = true;
    _error = null;
    if (reset) {
      _items.clear();
      _nextPage = 0;
      _last = false;
    }
    notifyListeners();
    try {
      final result = await _fetch(_nextPage);
      if (!_current(generation)) return;
      final key = identity;
      if (key == null) {
        _items.addAll(result.items);
      } else {
        final seen = _items.map(key).toSet();
        _items.addAll(result.items.where((item) => seen.add(key(item))));
      }
      _nextPage++;
      _last = result.last;
    } catch (error) {
      if (_current(generation)) _error = displayError(error);
    } finally {
      if (_current(generation)) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  bool _current(int generation) => !_disposed && generation == _generation;

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
