import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../application/common/paged_controller.dart';
import '../../../domain/models/event_options.dart';
import '../../../domain/models/page_data.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/paged_list.dart';

Future<T?> chooseEventOption<T extends EventOption>(
  BuildContext context, {
  required String title,
  required Future<PageData<T>> Function(String query, int page) load,
  bool searchable = false,
}) => showModalBottomSheet<T>(
  context: context, isScrollControlled: true, useSafeArea: true,
  builder: (_) => FractionallySizedBox(heightFactor: 0.85,
    child: _OptionPicker<T>(title: title, load: load, searchable: searchable)),
);

class _OptionPicker<T extends EventOption> extends StatefulWidget {
  const _OptionPicker({required this.title, required this.load, required this.searchable});
  final String title;
  final Future<PageData<T>> Function(String, int) load;
  final bool searchable;
  @override
  State<_OptionPicker<T>> createState() => _OptionPickerState<T>();
}

class _OptionPickerState<T extends EventOption> extends State<_OptionPicker<T>> {
  String _query = '';
  final _search = TextEditingController();

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: Column(children: [
      ListTile(title: Text(widget.title), trailing: IconButton(
        tooltip: AppStrings.cancel, onPressed: () => Navigator.pop(context),
        icon: const Icon(Icons.close))),
      if (widget.searchable)
        Padding(padding: const EdgeInsets.symmetric(horizontal: AppSizes.medium),
          child: TextField(controller: _search, maxLength: 255,
            textInputAction: TextInputAction.search,
            onSubmitted: (value) => setState(() => _query = value.trim()),
            decoration: InputDecoration(labelText: AppStrings.search,
              suffixIcon: IconButton(tooltip: AppStrings.search, icon: const Icon(Icons.search),
                onPressed: () => setState(() => _query = _search.text.trim()))))),
      Expanded(child: ChangeNotifierProvider<PagedController<T>>(
        key: ValueKey(_query),
        create: (_) => PagedController<T>((page) => widget.load(_query, page))..start(),
        child: Builder(builder: (context) => PagedList<T>(
          controller: context.read<PagedController<T>>(), emptyText: AppStrings.noResults,
          itemBuilder: (context, option) => ListTile(title: Text(option.name),
            subtitle: option.subtitle == null ? null : Text(option.subtitle!),
            onTap: () => Navigator.pop(context, option)),
        )),
      )),
    ]),
  );
}
