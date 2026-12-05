import 'package:flutter/material.dart';
import 'goong_map_preview.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../domain/models/event_options.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

/// Only valid coordinates or a nonempty address are sent to Google Maps.
Uri? eventMapUri(EventPlace? place, {required bool directions}) {
  if (place == null) return null;
  final lat = place.latitude;
  final lng = place.longitude;
  final valid = lat != null &&
      lng != null &&
      lat.isFinite &&
      lng.isFinite &&
      lat >= -90 &&
      lat <= 90 &&
      lng >= -180 &&
      lng <= 180;
  final query = valid ? '$lat,$lng' : place.address?.trim();
  if (query == null || query.isEmpty) return null;
  return Uri.https(
      'www.google.com', directions ? '/maps/dir/' : '/maps/search/', {
    'api': '1',
    if (directions) 'destination': query else 'query': query,
  });
}

class EventLocationCard extends StatelessWidget {
  const EventLocationCard({super.key, required this.place, this.error});
  final EventPlace? place;
  final String? error;

  Future<void> _map(BuildContext context, {bool directions = false}) async {
    final uri = eventMapUri(place, directions: directions);
    if (uri == null) return;
    final consent = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text(AppStrings.mapTitle),
              content: const Text(AppStrings.mapExternal),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text(AppStrings.cancel)),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(directions
                        ? AppStrings.directions
                        : AppStrings.openMap)),
              ],
            ));
    if (consent != true || !context.mounted) return;
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // No bearer token or application data is sent to the map provider.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(AppStrings.mapError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = place;
    final hasMap = eventMapUri(current, directions: false) != null;
    return Card(
        child: Padding(
      padding: const EdgeInsets.all(AppSizes.medium),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(AppStrings.locationLabel,
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSizes.small),
        Text(current?.name ?? AppStrings.noSelection),
        if (current?.address?.isNotEmpty ?? false) Text(current!.address!),
        if (error != null) Text(error!),
        if (hasMap) ...[
          GoongMapPreview(
              latitude: current?.latitude, longitude: current?.longitude),
          OutlinedButton.icon(
              onPressed: () => _map(context),
              icon: const Icon(Icons.map_outlined),
              label: const Text(AppStrings.openMap)),
          OutlinedButton.icon(
              onPressed: () => _map(context, directions: true),
              icon: const Icon(Icons.directions),
              label: const Text(AppStrings.directions)),
        ] else
          const Text(AppStrings.mapUnavailable),
      ]),
    ));
  }
}
