import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../domain/models/event_options.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';

class EventLocationCard extends StatelessWidget {
  const EventLocationCard({super.key, required this.place, this.error});
  final EventPlace? place;
  final String? error;

  Future<void> _map(BuildContext context, {bool directions = false}) async {
    final current = place;
    if (current == null) return;
    final coordinates = current.latitude != null && current.longitude != null;
    final query = coordinates
        ? '${current.latitude},${current.longitude}'
        : current.address;
    if (query == null || query.trim().isEmpty) return;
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
      final uri = Uri.https(
          'www.google.com', directions ? '/maps/dir/' : '/maps/search/', {
        'api': '1',
        if (directions) 'destination': query else 'query': query
      });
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
    final hasMap = current != null &&
        ((current.latitude != null && current.longitude != null) ||
            (current.address?.trim().isNotEmpty ?? false));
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
