import 'package:flutter/material.dart';
import '../api_client/api_error.dart';
import '../domain/models.dart';

class PagedList<T> extends StatefulWidget {
  const PagedList({super.key, required this.load, required this.itemBuilder,
    required this.emptyText});
  final Future<PageData<T>> Function(int page) load;
  final Widget Function(BuildContext, T) itemBuilder;
  final String emptyText;
  @override
  State<PagedList<T>> createState() => _PagedListState<T>();
}

class _PagedListState<T> extends State<PagedList<T>> {
  final List<T> _items = [];
  int _page = 0, _generation = 0;
  bool _last = false, _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    if (!reset && (_loading || _last)) return;
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
      if (reset) {
        _items.clear();
        _page = 0;
        _last = false;
      }
    });
    try {
      final result = await widget.load(_page);
      if (!mounted || generation != _generation) return;
      setState(() {
        _items.addAll(result.items);
        _page++;
        _last = result.last;
      });
    } catch (e) {
      if (mounted && generation == _generation) {
        setState(() => _error = displayError(e));
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: () => _load(reset: true),
    child: ListView(physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16), children: [
        for (final item in _items) widget.itemBuilder(context, item),
        if (_loading) const Padding(padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator())),
        if (_error != null) ...[
          Text(_error!, textAlign: TextAlign.center),
          TextButton(onPressed: () => _load(), child: const Text('Thử lại')),
        ] else if (!_loading && _items.isEmpty && _last)
          Padding(padding: const EdgeInsets.all(24), child: Text(widget.emptyText,
            textAlign: TextAlign.center))
        else if (!_last && !_loading)
          OutlinedButton(onPressed: () => _load(), child: const Text('Tải thêm')),
      ]),
  );
}
