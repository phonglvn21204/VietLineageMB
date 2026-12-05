import 'package:flutter/material.dart';

import '../../../application/events/location_management_controller.dart';
import '../../../domain/models/event_options.dart';
import '../../../domain/repositories/event_feature_repository.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import '../widgets/place_form.dart';

class LocationManagementScreen extends StatefulWidget {
  const LocationManagementScreen(
      {super.key, required this.clanId, required this.repository});
  final int clanId;
  final EventFeatureRepository repository;

  @override
  State<LocationManagementScreen> createState() =>
      _LocationManagementScreenState();
}

class _LocationManagementScreenState extends State<LocationManagementScreen> {
  late final controller =
      LocationManagementController(widget.clanId, widget.repository)..open();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _edit([EventPlace? item]) async {
    await showManagedPlaceForm(context,
        original: item,
        suggestions: controller.suggestions,
        resolve: controller.resolve,
        save: (draft) => controller.save(draft, original: item),
        active: () => controller.active && controller.owner,
        error: () => controller.error);
  }

  Future<void> _delete(EventPlace item) async {
    final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text(AppStrings.locationDelete),
              content: Text(AppStrings.locationDeleteConfirm(item.name)),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text(AppStrings.cancel)),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text(AppStrings.locationDelete)),
              ],
            ));
    if (accepted == true && mounted) await controller.delete(item);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.locationsManage)),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              if (!controller.owner) {
                return controller.busy
                    ? const LoadingView()
                    : ErrorRetryView(
                        message:
                            controller.error ?? AppStrings.permissionUnknown,
                        onRetry: controller.open);
              }
              return PagedList<EventPlace>(
                controller: controller.places,
                emptyText: AppStrings.locationEmpty,
                header: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                        onPressed: controller.busy ? null : () => _edit(),
                        child: const Text(AppStrings.newPlace)),
                    const Text(AppStrings.locationEditWarning),
                    if (controller.busy) const LoadingView(),
                    if (controller.error != null)
                      ErrorRetryView(
                          message: controller.error!, onRetry: controller.open),
                  ],
                ),
                itemBuilder: (context, item) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.medium),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(item.name,
                            style: Theme.of(context).textTheme.titleMedium),
                        Text(AppStrings.locationTypeLabel(item.type)),
                        Text(AppStrings.locationVisibilityLabel(
                            item.visibility)),
                        if (item.address != null) Text(item.address!),
                        if (item.description != null) Text(item.description!),
                        Wrap(spacing: AppSizes.small, children: [
                          OutlinedButton(
                              onPressed:
                                  controller.busy ? null : () => _edit(item),
                              child: const Text(AppStrings.locationEdit)),
                          TextButton(
                              onPressed:
                                  controller.busy ? null : () => _delete(item),
                              child: const Text(AppStrings.locationDelete)),
                        ]),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
}
