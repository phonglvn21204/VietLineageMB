import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../application/member_tools/restoration_controller.dart';
import '../../../domain/models/restoration.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../widgets/restoration_photos.dart';
import '../widgets/restoration_status_badge.dart';

class RestorationJobScreen extends StatefulWidget {
  const RestorationJobScreen({
    super.key,
    required this.controller,
    required this.initial,
  });

  final RestorationController controller;
  final RestorationJob initial;

  @override
  State<RestorationJobScreen> createState() => _RestorationJobScreenState();
}

class _RestorationJobScreenState extends State<RestorationJobScreen> {
  late RestorationJob _job = widget.initial;
  Timer? _timer;
  bool _loading = false;
  bool _cancelling = false;
  String? _error;
  Future<Uint8List>? _original;
  Future<Uint8List>? _result;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _scheduleRefresh() {
    _timer?.cancel();
    if (const {'PENDING', 'PROCESSING', 'SAVING'}.contains(_job.status)) {
      _timer = Timer(const Duration(seconds: 5), _refresh);
    }
  }

  Future<void> _refresh() async {
    if (_loading || _cancelling) return;
    _timer?.cancel();
    setState(() => _loading = true);
    try {
      final job = await widget.controller.job(_job.id);
      if (!mounted) return;
      setState(() {
        _job = job;
        _error = null;
        if (!job.hasResult) _result = null;
      });
      _scheduleRefresh();
    } catch (error) {
      if (mounted) setState(() => _error = displayError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppStrings.restorationCancelJob),
        content: const Text(AppStrings.restorationCancelPrompt),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.restorationKeepJob),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(AppStrings.restorationCancelJob),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _job.status != 'PENDING') return;
    _timer?.cancel();
    setState(() => _cancelling = true);
    try {
      final job = await widget.controller.cancel(_job);
      if (mounted) setState(() => _job = job);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(displayError(error))),
      );
    } finally {
      if (mounted) {
        setState(() => _cancelling = false);
        await _refresh();
      }
    }
  }

  void _loadOriginal() =>
      setState(() => _original = widget.controller.original(_job.id));

  void _loadResult() =>
      setState(() => _result = widget.controller.result(_job.id));

  @override
  Widget build(BuildContext context) {
    final reason = AppStrings.restorationFailure(_job.status, _job.errorCode);
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.restorationJobNumber(_job.id)),
        actions: [
          IconButton(
            onPressed: _loading || _cancelling ? null : _refresh,
            tooltip: AppStrings.refresh,
            icon: const Icon(AppAssets.refreshIcon),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSizes.page),
            children: [
              if (_loading || _cancelling) const LinearProgressIndicator(),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: restorationStatusBadge(_job.status),
              ),
              const SizedBox(height: AppSizes.gap),
              if (reason != null) Text(reason),
              if (_error case final String error)
                ErrorRetryView(message: error, onRetry: _refresh),
              const SizedBox(height: AppSizes.gap),
              if (_job.status == 'PENDING') ...[
                OutlinedButton(
                  onPressed: _loading || _cancelling || _error != null
                      ? null
                      : _cancel,
                  child: const Text(AppStrings.restorationCancelJob),
                ),
                const SizedBox(height: AppSizes.gap),
              ],
              OutlinedButton(
                onPressed: _loadOriginal,
                child: const Text(AppStrings.restorationViewOriginal),
              ),
              if (_job.hasResult) ...[
                const SizedBox(height: AppSizes.gap),
                OutlinedButton(
                  onPressed: () {
                    if (_original == null) _loadOriginal();
                    _loadResult();
                  },
                  child: const Text(AppStrings.restorationViewResult),
                ),
              ],
              const SizedBox(height: AppSizes.gap),
              RestorationPhotos(
                requestId: _job.id,
                original: _original,
                result: _result,
                onOriginalRetry: _loadOriginal,
                onResultRetry: _loadResult,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
