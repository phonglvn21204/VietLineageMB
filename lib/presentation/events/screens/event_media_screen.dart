import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../application/events/event_media_controller.dart';
import '../../../domain/models/event_media.dart';
import '../../../domain/models/private_photo.dart';
import '../../../domain/repositories/event_feature_repository.dart';
import '../../../domain/repositories/event_media_repository.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../../shared_ui/widgets/paged_list.dart';

class EventMediaScreen extends StatefulWidget {
  const EventMediaScreen(
      {super.key,
      required this.clanId,
      required this.eventId,
      required this.events,
      required this.repository});
  final int clanId, eventId;
  final EventFeatureRepository events;
  final EventMediaRepository repository;
  @override
  State<EventMediaScreen> createState() => _EventMediaScreenState();
}

class _EventMediaScreenState extends State<EventMediaScreen> {
  late final controller = EventMediaController(
      widget.clanId, widget.eventId, widget.events, widget.repository);
  bool _picking = false;
  @override
  void initState() {
    super.initState();
    controller.open();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _message(String value) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));
    }
  }

  Future<void> _pick() async {
    if (_picking || !controller.canWrite) return;
    setState(() => _picking = true);
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (!mounted || picked == null) return;
      if (await picked.length() > 20971520) {
        _message(AppStrings.eventMediaInvalid);
        return;
      }
      final photo =
          PrivatePhoto.parse(await picked.readAsBytes(), maxBytes: 20971520);
      if (!mounted) return;
      if (photo == null) {
        _message(AppStrings.eventMediaInvalid);
        return;
      }
      await controller.add(photo);
    } catch (cause) {
      _message(displayError(cause));
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _view(EventMedia item) async {
    try {
      final consent = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
                  title: const Text(AppStrings.proofView),
                  content: const Text(AppStrings.eventMediaExternal),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text(AppStrings.cancel)),
                    FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text(AppStrings.proofView))
                  ]));
      if (!mounted || consent != true) return;
      final uri = await controller.download(item.id);
      if (!mounted || !controller.active) return;
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        _message(AppStrings.mediaStorageUnavailable);
      }
    } catch (cause) {
      _message(displayError(cause));
    }
  }

  Future<void> _detach(EventMedia item) async {
    final accepted = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
                title: const Text(AppStrings.eventMediaDetach),
                content: const Text(AppStrings.eventMediaDetachConfirm),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text(AppStrings.cancel)),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text(AppStrings.eventMediaDetach))
                ]));
    if (mounted && accepted == true) {
      await controller.change(item, attach: false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text(AppStrings.eventMedia)),
      body: SafeArea(
          child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                if (controller.event == null) {
                  return controller.busy
                      ? const LoadingView()
                      : ErrorRetryView(
                          message: controller.error ?? AppStrings.unknownError,
                          onRetry: controller.open);
                }
                return Column(children: [
                  if (controller.error != null)
                    Padding(
                        padding: const EdgeInsets.all(AppSizes.medium),
                        child: Text(controller.error!)),
                  if (controller.busy || _picking)
                    const LinearProgressIndicator(),
                  if (controller.canRetry)
                    FilledButton(
                        onPressed: controller.retry,
                        child: const Text(AppStrings.financeRetryIntent)),
                  if (controller.blocked && !controller.canRetry)
                    OutlinedButton(
                        onPressed: controller.busy ? null : controller.open,
                        child: const Text(AppStrings.donationCheck)),
                  if (controller.owner)
                    Wrap(spacing: AppSizes.small, children: [
                      FilledButton.icon(
                          onPressed:
                              controller.canWrite && !_picking ? _pick : null,
                          icon: const Icon(Icons.add_photo_alternate_outlined),
                          label: const Text(AppStrings.eventMediaAdd)),
                      if (controller.detached != null)
                        OutlinedButton(
                            onPressed: controller.canWrite
                                ? () => controller.change(controller.detached!,
                                    attach: true)
                                : null,
                            child: const Text(AppStrings.eventMediaReattach)),
                    ]),
                  Expanded(
                      child: PagedList<EventMedia>(
                          controller: controller.pages,
                          emptyText: AppStrings.eventMediaEmpty,
                          itemBuilder: (context, item) => Card(
                              child: ListTile(
                                  leading: const Icon(Icons.image_outlined),
                                  title: Text(AppStrings.eventMediaId(item.id)),
                                  subtitle: Text(
                                      '${item.mime} · ${(item.size / 1024).ceil()} KB\n${item.createdAt}'),
                                  onTap: controller.busy
                                      ? null
                                      : () => _view(item),
                                  trailing: controller.owner
                                      ? IconButton(
                                          onPressed: controller.canWrite
                                              ? () => _detach(item)
                                              : null,
                                          icon: const Icon(Icons.link_off),
                                          tooltip: AppStrings.eventMediaDetach)
                                      : null)))),
                ]);
              })));
}
