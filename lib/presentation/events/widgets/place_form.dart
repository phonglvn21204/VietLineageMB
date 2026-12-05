import 'package:flutter/material.dart';
import '../../../application/events/event_form_controller.dart';
import '../../../domain/models/event_options.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/app_dropdown.dart';
import 'goong_map_preview.dart';

Future<EventPlace?> showPlaceForm(
        BuildContext context, EventFormController controller) =>
    showManagedPlaceForm(context,
        suggestions: controller.suggestions,
        resolve: controller.resolvePlace,
        save: controller.createPlace,
        active: () => controller.active,
        error: () => controller.error);

Future<EventPlace?> showManagedPlaceForm(
  BuildContext context, {
  EventPlace? original,
  required Future<List<PlaceSuggestion>> Function(String) suggestions,
  required Future<PlaceDraft> Function(String) resolve,
  required Future<EventPlace?> Function(PlaceDraft) save,
  required bool Function() active,
  required String? Function() error,
}) =>
    showModalBottomSheet<EventPlace>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      useSafeArea: true,
      builder: (_) => _PlaceForm(
          original: original,
          suggestions: suggestions,
          resolve: resolve,
          save: save,
          active: active,
          error: error),
    );

class _PlaceForm extends StatefulWidget {
  const _PlaceForm(
      {this.original,
      required this.suggestions,
      required this.resolve,
      required this.save,
      required this.active,
      required this.error});
  final EventPlace? original;
  final Future<List<PlaceSuggestion>> Function(String) suggestions;
  final Future<PlaceDraft> Function(String) resolve;
  final Future<EventPlace?> Function(PlaceDraft) save;
  final bool Function() active;
  final String? Function() error;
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
  final _commune = TextEditingController();
  final _district = TextEditingController();
  final _province = TextEditingController();
  final _description = TextEditingController();
  static const _types = [
    'ANCESTRAL_HOUSE',
    'CLAN_TEMPLE',
    'CEMETERY',
    'HISTORICAL_SITE',
    'OTHER'
  ];
  static const _visibilities = ['PUBLIC', 'MEMBERS_ONLY', 'PRIVATE'];
  String _type = 'OTHER';
  String _visibility = 'MEMBERS_ONLY';

  @override
  void initState() {
    super.initState();
    final item = widget.original;
    if (item == null) return;
    _name.text = item.name;
    _address.text = item.streetAddress ?? '';
    _commune.text = item.commune ?? '';
    _district.text = item.district ?? '';
    _province.text = item.province ?? '';
    _description.text = item.description ?? '';
    _lat.text = item.latitude?.toString() ?? '';
    _lng.text = item.longitude?.toString() ?? '';
    _type = _types.contains(item.type) ? item.type : 'OTHER';
    _visibility = _visibilities.contains(item.visibility)
        ? item.visibility
        : 'MEMBERS_ONLY';
  }

  @override
  void dispose() {
    for (final field in [
      _name,
      _address,
      _lat,
      _lng,
      _query,
      _commune,
      _district,
      _province,
      _description
    ]) {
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
      final result = await widget.suggestions(query);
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
      final place = await widget.resolve(suggestion.id);
      if (!mounted) return;
      setState(() {
        _name.text = place.name;
        _address.text = place.address ?? '';
        _lat.text = place.latitude?.toString() ?? '';
        _lng.text = place.longitude?.toString() ?? '';
        _commune.text = place.commune ?? '';
        _district.text = place.district ?? '';
        _province.text = place.province ?? '';
        _suggestions = const [];
      });
    } catch (error) {
      if (mounted) setState(() => _error = displayError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _clearPin() {
    setState(() {
      _lat.clear();
      _lng.clear();
    });
  }

  Future<void> _save() async {
    if (_busy || !widget.active()) return;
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
        commune: _commune.text.trim(),
        district: _district.text.trim(),
        province: _province.text.trim(),
        description: _description.text.trim(),
        type: _type,
        visibility: _visibility,
        latitude: lat,
        longitude: lng);
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.save(draft);
    if (!mounted) return;
    if (result != null) {
      Navigator.pop(context, result);
    } else {
      setState(() {
        _busy = false;
        _error = widget.error() ?? AppStrings.rejected;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lat = double.tryParse(_lat.text.trim());
    final lng = double.tryParse(_lng.text.trim());
    return PopScope(
        canPop: !_busy,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              AppSizes.medium,
              AppSizes.medium,
              AppSizes.medium,
              MediaQuery.viewInsetsOf(context).bottom + AppSizes.large),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(
                widget.original == null
                    ? AppStrings.newPlace
                    : AppStrings.locationEdit,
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
                decoration: const InputDecoration(labelText: AppStrings.address)),
            for (final (controller, label) in [
              (_commune, AppStrings.locationCommune),
              (_district, AppStrings.locationDistrict),
              (_province, AppStrings.locationProvince),
              (_description, AppStrings.locationDescription),
            ])
              TextField(
                  controller: controller,
                  enabled: !_busy,
                  maxLength: 255,
                  decoration: InputDecoration(labelText: label)),
            AppDropdown<String>(
              value: _type,
              decoration:
                  const InputDecoration(labelText: AppStrings.locationType),
              items: [
                for (final type in _types)
                  DropdownMenuItem(
                      value: type,
                      child: Text(AppStrings.locationTypeLabel(type)))
              ],
              onChanged: _busy ? null : (value) => setState(() => _type = value!),
            ),
            const SizedBox(height: AppSizes.small),
            AppDropdown<String>(
              value: _visibility,
              decoration:
                  const InputDecoration(labelText: AppStrings.locationVisibility),
              items: [
                for (final value in _visibilities)
                  DropdownMenuItem(
                      value: value,
                      child: Text(AppStrings.locationVisibilityLabel(value)))
              ],
              onChanged:
                  _busy ? null : (value) => setState(() => _visibility = value!),
            ),
            const SizedBox(height: AppSizes.small),
            TextField(
                controller: _lat,
                enabled: !_busy,
                onChanged: (_) => setState(() {}),
                keyboardType: const TextInputType.numberWithOptions(
                    decimal: true, signed: true),
                decoration:
                    const InputDecoration(labelText: AppStrings.latitude)),
            const SizedBox(height: AppSizes.small),
            TextField(
                controller: _lng,
                enabled: !_busy,
                onChanged: (_) => setState(() {}),
                keyboardType: const TextInputType.numberWithOptions(
                    decimal: true, signed: true),
                decoration:
                    const InputDecoration(labelText: AppStrings.longitude)),
            if (validMapPoint(lat, lng))
              GoongMapPreview(
                  key: ValueKey((lat, lng)), latitude: lat, longitude: lng),
            if (_lat.text.isNotEmpty || _lng.text.isNotEmpty)
              TextButton(
                  onPressed: _busy ? null : _clearPin,
                  child: const Text(AppStrings.locationClearPin)),
            if (_error != null)
              Text(_error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            const SizedBox(height: AppSizes.medium),
            if (widget.original != null)
              const Text(AppStrings.locationEditWarning),
            FilledButton(
                onPressed: _busy ? null : _save,
                child: const Text(AppStrings.saveEvent)),
            TextButton(
                onPressed: _busy ? null : () => Navigator.pop(context),
                child: const Text(AppStrings.cancel)),
          ]),
        ));
  }
}
