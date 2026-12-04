import 'package:flutter/material.dart';
import '../../../application/events/event_form_controller.dart';
import '../../../domain/models/event_options.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

Future<EventPlace?> showPlaceForm(
        BuildContext context, EventFormController controller) =>
    showModalBottomSheet<EventPlace>(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        useSafeArea: true,
        builder: (_) => _PlaceForm(controller: controller));

class _PlaceForm extends StatefulWidget {
  const _PlaceForm({required this.controller});
  final EventFormController controller;
  @override
  State<_PlaceForm> createState() => _PlaceFormState();
}

class _PlaceFormState extends State<_PlaceForm> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  final _query = TextEditingController();
  List<PlaceSuggestion> _suggestions = const [];
  bool _busy = false;
  String? _error;
  String? _commune, _district, _province;

  @override
  void dispose() {
    for (final field in [_name, _address, _lat, _lng, _query]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _search() async {
    final query = _query.text.trim();
    if (_busy ||
        query.length < 2 ||
        query.length > 120 ||
        query.contains(RegExp(r'[\r\n]'))) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _suggestions = const [];
    });
    try {
      final result = await widget.controller.suggestions(query);
      if (mounted) setState(() => _suggestions = result);
    } catch (error) {
      if (mounted) setState(() => _error = displayError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _select(PlaceSuggestion suggestion) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final place = await widget.controller.resolvePlace(suggestion.id);
      if (!mounted) return;
      setState(() {
        _name.text = place.name;
        _address.text = place.address ?? '';
        _lat.text = place.latitude?.toString() ?? '';
        _lng.text = place.longitude?.toString() ?? '';
        _commune = place.commune;
        _district = place.district;
        _province = place.province;
        _suggestions = const [];
      });
    } catch (error) {
      if (mounted) setState(() => _error = displayError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_busy || !widget.controller.active) return;
    final name = _name.text.trim();
    final lat = double.tryParse(_lat.text.trim());
    final lng = double.tryParse(_lng.text.trim());
    final blank = _lat.text.trim().isEmpty && _lng.text.trim().isEmpty;
    if (name.length < 2 || name.length > 255) {
      setState(() => _error = AppStrings.placeNameError);
      return;
    }
    if (!blank &&
        (lat == null ||
            lng == null ||
            !lat.isFinite ||
            !lng.isFinite ||
            lat.abs() > 90 ||
            lng.abs() > 180)) {
      setState(() => _error = AppStrings.coordinatesError);
      return;
    }
    final draft = PlaceDraft(
        name: name,
        address: _address.text.trim().isEmpty ? null : _address.text.trim(),
        commune: _commune,
        district: _district,
        province: _province,
        latitude: lat,
        longitude: lng);
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.controller.createPlace(draft);
    if (!mounted) return;
    if (result != null) {
      Navigator.pop(context, result);
    } else {
      setState(() {
        _busy = false;
        _error = widget.controller.error ?? AppStrings.rejected;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !_busy,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            AppSizes.medium,
            AppSizes.medium,
            AppSizes.medium,
            MediaQuery.viewInsetsOf(context).bottom + AppSizes.large),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(AppStrings.newPlace,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSizes.medium),
          TextField(
              controller: _query,
              maxLength: 120,
              enabled: !_busy,
              decoration: InputDecoration(
                  labelText: AppStrings.findPlace,
                  hintText: AppStrings.searchPlaceHint,
                  suffixIcon: IconButton(
                      tooltip: AppStrings.search,
                      onPressed: _busy ? null : _search,
                      icon: const Icon(Icons.search))),
              onSubmitted: (_) => _search()),
          if (_busy) const LinearProgressIndicator(),
          for (final item in _suggestions)
            ListTile(
                title: Text(item.label),
                onTap: _busy ? null : () => _select(item)),
          TextField(
              controller: _name,
              maxLength: 255,
              enabled: !_busy,
              decoration:
                  const InputDecoration(labelText: AppStrings.placeName)),
          TextField(
              controller: _address,
              maxLength: 255,
              enabled: !_busy,
              onChanged: (_) {
                _commune = null;
                _district = null;
                _province = null;
              },
              decoration: const InputDecoration(labelText: AppStrings.address)),
          const SizedBox(height: AppSizes.small),
          TextField(
              controller: _lat,
              enabled: !_busy,
              keyboardType: const TextInputType.numberWithOptions(
                  decimal: true, signed: true),
              decoration:
                  const InputDecoration(labelText: AppStrings.latitude)),
          const SizedBox(height: AppSizes.small),
          TextField(
              controller: _lng,
              enabled: !_busy,
              keyboardType: const TextInputType.numberWithOptions(
                  decimal: true, signed: true),
              decoration:
                  const InputDecoration(labelText: AppStrings.longitude)),
          if (_error != null)
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          const SizedBox(height: AppSizes.medium),
          const Text(AppStrings.placeVisibilityNote),
          FilledButton(
              onPressed: _busy ? null : _save,
              child: const Text(AppStrings.saveEvent)),
          TextButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
              child: const Text(AppStrings.cancel)),
        ]),
      ));
}
