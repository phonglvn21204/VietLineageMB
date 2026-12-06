import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';

import '../../../application/member_tools/member_tools_controller.dart';
import '../../../application/member_tools/restoration_controller.dart';
import '../../../domain/models/restoration.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../../shared_ui/widgets/heritage_banner.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import '../../../shared_ui/widgets/workspace_heading.dart';
import '../widgets/restoration_status_badge.dart';
import 'restoration_job_screen.dart';

class PhotoRestorationScreen extends StatefulWidget {
  const PhotoRestorationScreen(
      {super.key, required this.controller, required this.usage});
  final RestorationController controller;
  final RestorationUsage usage;

  @override
  State<PhotoRestorationScreen> createState() => _PhotoRestorationScreenState();
}

class _PhotoRestorationScreenState extends State<PhotoRestorationScreen> {
  RestorationFilter? _filter;
  late var _jobs = widget.controller.openJobs(_filter);
  late Future<RestorationUsage?> _usage = Future.value(widget.usage);

  void _changeFilter(RestorationFilter? filter) {
    if (_filter == filter) return;
    _jobs.dispose();
    setState(() {
      _filter = filter;
      _jobs = widget.controller.openJobs(filter);
    });
  }

  @override
  void dispose() {
    _jobs.dispose();
    super.dispose();
  }

  Future<void> _open(RestorationJob job) async {
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) =>
          RestorationJobScreen(controller: widget.controller, initial: job),
    ));
    if (mounted) await _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _usage = widget.controller.usage());
    await _jobs.refresh();
  }

  Future<void> _create(RestorationUsage usage) async {
    final job =
        await Navigator.of(context).push<RestorationJob>(MaterialPageRoute(
      builder: (_) => _RestorationForm(
        controller: widget.controller,
        canSubmit: usage.remaining > 0,
      ),
    ));
    if (job != null && mounted) await _open(job);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.restorePhoto), actions: [
          IconButton(
              onPressed: _refresh,
              tooltip: AppStrings.refresh,
              icon: const Icon(AppAssets.refreshIcon)),
        ]),
        body: SafeArea(
            child: PagedList<RestorationJob>(
          controller: _jobs,
          onRefresh: _refresh,
          emptyText: AppStrings.restorationNoJobs,
          header:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FutureBuilder<RestorationUsage?>(
              future: _usage,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorRetryView(
                      message: displayError(snapshot.error!),
                      onRetry: _refresh);
                }
                final usage = snapshot.data;
                if (usage == null) {
                  return const Text(AppStrings.restorationOwnerOnly);
                }
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const WorkspaceHeading(
                        title: AppStrings.restorePhoto,
                        description: AppStrings.restorePhotoSubtitle,
                        icon: AppAssets.restorePhotoIcon,
                      ),
                      const SizedBox(height: AppSizes.gap),
                      _QuotaCard(usage: usage),
                      const SizedBox(height: AppSizes.gap),
                      FilledButton(
                          onPressed: () => _create(usage),
                          child: const Text(AppStrings.restorationChoosePhoto)),
                    ]);
              },
            ),
            DropdownButton<RestorationFilter>(
              isExpanded: true,
              value: _filter,
              items: [
                const DropdownMenuItem(
                    child: Text(AppStrings.restorationAllStatuses)),
                for (final filter in RestorationFilter.values)
                  DropdownMenuItem(
                    value: filter,
                    child: Text(AppStrings.restorationStatus(
                        filter.name.toUpperCase())),
                  ),
              ],
              onChanged: _changeFilter,
            ),
          ]),
          itemBuilder: (context, job) => Card(
              child: ListTile(
            title: Text(AppStrings.restorationJobNumber(job.id)),
            subtitle: Align(
              alignment: AlignmentDirectional.centerStart,
              child: restorationStatusBadge(job.status),
            ),
            trailing: const Icon(AppAssets.nextIcon),
            onTap: () => _open(job),
          )),
        )),
      );
}

class _QuotaCard extends StatelessWidget {
  const _QuotaCard({required this.usage});

  final RestorationUsage usage;

  @override
  Widget build(BuildContext context) {
    final remaining = AppStrings.restorationRemaining(usage.remaining);
    final quota = AppStrings.restorationQuota(
        usage.limit, usage.consumed, usage.reserved);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(AppStrings.restorationQuotaTitle,
                style: Theme.of(context).textTheme.titleMedium),
            Text(remaining, style: Theme.of(context).textTheme.titleLarge),
            if (usage.limit > 0) ...[
              const SizedBox(height: AppSizes.gap),
              LinearProgressIndicator(
                value: ((usage.consumed + usage.reserved) / usage.limit)
                    .clamp(0.0, 1.0),
                semanticsLabel: quota,
              ),
            ],
            const SizedBox(height: AppSizes.small),
            Text(quota),
          ],
        ),
      ),
    );
  }
}

class _RestorationForm extends StatefulWidget {
  const _RestorationForm({required this.controller, required this.canSubmit});
  final RestorationController controller;
  final bool canSubmit;

  @override
  State<_RestorationForm> createState() => _RestorationFormState();
}

class _RestorationFormState extends State<_RestorationForm> {
  Uint8List? _bytes;
  RestorationUpload? _upload;
  int? _uploadId;
  String? _key;
  String? _error;
  RestorationMode _mode = RestorationMode.restore;
  bool _consent = false;
  bool _busy = false;

  Future<void> _pick() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: AppSizes.uploadPhotoMaxDimension,
        maxHeight: AppSizes.uploadPhotoMaxDimension,
        imageQuality: AppSizes.uploadPhotoQuality,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      final size = await file.length();
      if (size < 1 || size > restorationMaxBytes) {
        if (mounted) {
          setState(() => _error = AppStrings.restorationInvalidPhoto);
        }
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > restorationMaxBytes ||
          restorationPhotoMime(bytes) == null) {
        if (mounted) {
          setState(() => _error = AppStrings.restorationInvalidPhoto);
        }
        return;
      }
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      try {
        final descriptor = await ui.ImageDescriptor.encoded(buffer);
        try {
          if (descriptor.width * descriptor.height > restorationMaxPixels) {
            if (mounted) {
              setState(() => _error = AppStrings.restorationPhotoDimensions);
            }
            return;
          }
        } finally {
          descriptor.dispose();
        }
      } finally {
        buffer.dispose();
      }
      if (mounted) {
        setState(() {
          _bytes = bytes;
          _upload = null;
          _uploadId = null;
          _consent = false;
        });
      }
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _error = switch (error.code) {
            'photo_access_denied' ||
            'photo_access_restricted' =>
              AppStrings.photoLibraryPermission,
            _ => AppStrings.photoPickerUnavailable,
          });
    } catch (_) {
      if (mounted) setState(() => _error = AppStrings.restorationInvalidPhoto);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    final bytes = _bytes;
    if (!widget.canSubmit || _busy || bytes == null || !_consent) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final upload = _upload ??=
          await widget.controller.prepare(bytes, (id) => _uploadId = id);
      if (!mounted) return;
      final job = await widget.controller
          .submit(upload, _mode, _key ??= MemberToolsController.requestId());
      if (mounted) Navigator.of(context).pop(job);
    } catch (error) {
      if (mounted) setState(() => _error = displayError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recoverUpload() async {
    final id = _uploadId;
    if (id == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final upload = await widget.controller.recoverUpload(id);
      if (mounted) setState(() => _upload = upload);
    } catch (error) {
      if (mounted) setState(() => _error = displayError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_busy,
        child: Scaffold(
          appBar: AppBar(title: const Text(AppStrings.startRestoration)),
          body: SafeArea(
              child: ListView(
                  padding: const EdgeInsets.all(AppSizes.page),
                  children: [
                if (_bytes case final Uint8List bytes)
                  AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Image.memory(bytes,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Center(
                              child:
                                  Text(AppStrings.restorationInvalidPhoto)))),
                OutlinedButton(
                    onPressed: _busy || _key != null ? null : _pick,
                    child: const Text(AppStrings.restorationChoosePhoto)),
                if (!widget.canSubmit)
                  const Text(AppStrings.restorationNoQuota),
                DropdownButton<RestorationMode>(
                  isExpanded: true,
                  value: _mode,
                  items: const [
                    DropdownMenuItem(
                        value: RestorationMode.restore,
                        child: Text(AppStrings.restorationBasicMode)),
                    DropdownMenuItem(
                        value: RestorationMode.colorize,
                        child: Text(AppStrings.restorationColorMode)),
                  ],
                  onChanged: _busy || _key != null
                      ? null
                      : (mode) => setState(() => _mode = mode!),
                ),
                CheckboxListTile(
                    value: _consent,
                    title: const Text(AppStrings.restorationSubmitConsent),
                    onChanged: _busy
                        ? null
                        : (value) => setState(() => _consent = value ?? false)),
                if (_error case final String error)
                  Text(error,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                if (_uploadId != null && _upload == null)
                  OutlinedButton(
                    onPressed: _busy ? null : _recoverUpload,
                    child: const Text(AppStrings.restorationCheckUpload),
                  ),
                FilledButton(
                    onPressed: !widget.canSubmit ||
                            _busy ||
                            _bytes == null ||
                            !_consent ||
                            (_uploadId != null && _upload == null)
                        ? null
                        : _submit,
                    child: const Text(AppStrings.startRestoration)),
                if (_busy) const LinearProgressIndicator(),
                if (_bytes == null) ...[
                  const SizedBox(height: AppSizes.medium),
                  const HeritageBanner(
                    asset: AppAssets.ceremonyPhoto03,
                    sourceAspectRatio: AppSizes.ceremonyPhotoRatio,
                  ),
                  const SizedBox(height: AppSizes.small),
                  const Text(AppStrings.restorationIllustration),
                ],
              ])),
        ),
      );
}
