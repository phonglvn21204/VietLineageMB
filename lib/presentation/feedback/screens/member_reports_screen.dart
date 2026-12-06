import 'package:flutter/material.dart';

import '../../../application/member_tools/member_tools_controller.dart';
import '../../../application/member_tools/request_center_controller.dart';
import '../widgets/request_center_body.dart';
import '../../../domain/repositories/member_tools_repository.dart';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import '../../../shared_ui/widgets/workspace_heading.dart';
import '../../../shared_ui/widgets/status_badge.dart';

StatusBadge _reportStatus(String status) => StatusBadge(
      AppStrings.reportStatus(status),
      tone: switch (status) {
        'PENDING' || 'REVIEWING' => StatusTone.pending,
        'RESOLVED' => StatusTone.success,
        'REJECTED' => StatusTone.failure,
        _ => StatusTone.neutral,
      },
    );

class MemberReportsScreen extends StatefulWidget {
  const MemberReportsScreen({super.key, required this.tools, this.center});

  final MemberToolsController tools;
  final RequestCenterController? center;

  @override
  State<MemberReportsScreen> createState() => _MemberReportsScreenState();
}

class _MemberReportsScreenState extends State<MemberReportsScreen> {
  ReportFilter? _filter;
  late var _reports = widget.tools.openReports();

  void _selectFilter(ReportFilter? filter) {
    if (_filter == filter) return;
    _reports.dispose();
    setState(() {
      _filter = filter;
      _reports = widget.tools.openReports(filter);
    });
  }

  Future<void> _open(int id) async {
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => _ReportDetailScreen(tools: widget.tools, id: id),
    ));
    if (mounted) await _reports.refresh();
  }

  @override
  void initState() {
    super.initState();
    widget.center?.open();
  }

  bool _checkingTarget = false;
  String? _targetError;

  @override
  void dispose() {
    if (widget.center == null) {
      _reports.dispose();
    } else {
      widget.center!.dispose();
    }
    super.dispose();
  }

  Future<void> _compose() async {
    if (_checkingTarget) return;
    setState(() {
      _checkingTarget = true;
      _targetError = null;
    });
    try {
      await widget.tools.checkReportTarget();
    } catch (error) {
      if (mounted) setState(() => _targetError = displayError(error));
      return;
    } finally {
      if (mounted) setState(() => _checkingTarget = false);
    }
    if (!mounted) return;
    final sent = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => _ReportForm(tools: widget.tools)),
    );
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(AppStrings.feedbackSent)));
      if (widget.center case final center?) {
        await center.open();
      } else {
        await _reports.refresh();
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.feedbackTitle)),
        body: SafeArea(
          child: widget.center != null
              ? RequestCenterBody(
                  center: widget.center!,
                  onCompose: _checkingTarget ? null : _compose,
                  targetError: _targetError)
              : PagedList<ReportReceipt>(
                  controller: _reports,
                  emptyText: _filter == null
                      ? AppStrings.noReports
                      : AppStrings.reportNoMatch,
                  header: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const WorkspaceHeading(
                          title: AppStrings.feedbackTitle,
                          description: AppStrings.feedbackTracking,
                          icon: AppAssets.feedbackIcon,
                        ),
                        const SizedBox(height: AppSizes.gap),
                        FilledButton(
                            onPressed: _checkingTarget ? null : _compose,
                            child: Text(_checkingTarget
                                ? AppStrings.loading
                                : AppStrings.sendFeedback)),
                        if (_targetError case final String message)
                          Text(message,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error)),
                        const SizedBox(height: AppSizes.medium),
                        Text(AppStrings.feedbackMine,
                            style: Theme.of(context).textTheme.titleMedium),
                        DropdownButton<ReportFilter>(
                          isExpanded: true,
                          value: _filter,
                          items: [
                            const DropdownMenuItem(
                                child: Text(AppStrings.reportAllStatuses)),
                            for (final filter in ReportFilter.values)
                              DropdownMenuItem(
                                value: filter,
                                child: Text(AppStrings.reportStatus(
                                    filter.name.toUpperCase())),
                              ),
                          ],
                          onChanged: _selectFilter,
                        ),
                      ]),
                  itemBuilder: (context, item) => Card(
                      child: ListTile(
                    title: Text(AppStrings.reportNumber(item.id)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (DateFormatter.eventTime(item.submittedAt)
                            case final String date)
                          Text(date),
                        _reportStatus(item.status),
                      ],
                    ),
                    trailing: const Icon(AppAssets.nextIcon),
                    onTap: () => _open(item.id),
                  )),
                ),
        ),
      );
}

class _ReportDetailScreen extends StatefulWidget {
  const _ReportDetailScreen({required this.tools, required this.id});

  final MemberToolsController tools;
  final int id;

  @override
  State<_ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<_ReportDetailScreen> {
  late Future<ReportDetail> _detail = widget.tools.report(widget.id);
  Future<void> _refresh() async {
    setState(() => _detail = widget.tools.report(widget.id));
    await _detail.then<void>((_) {}, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar:
            AppBar(title: Text(AppStrings.reportNumber(widget.id)), actions: [
          IconButton(
              onPressed: _refresh,
              tooltip: AppStrings.refresh,
              icon: const Icon(AppAssets.refreshIcon)),
        ]),
        body: SafeArea(
            child: FutureBuilder<ReportDetail>(
          future: _detail,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: LoadingView());
            }
            if (snapshot.hasError) {
              return Center(
                  child: ErrorRetryView(
                message: displayError(snapshot.error!),
                onRetry: _refresh,
              ));
            }
            final detail = snapshot.requireData;
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSizes.page),
                  children: [
                    Card(
                        child: ListTile(
                      title: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: _reportStatus(detail.receipt.status),
                      ),
                      subtitle: Text(
                          DateFormatter.eventTime(detail.receipt.submittedAt) ??
                              detail.receipt.submittedAt),
                    )),
                    Card(
                        child: ListTile(
                            title: const Text(AppStrings.feedbackDetails),
                            subtitle: Text(detail.description ??
                                AppStrings.reportContentUnavailable))),
                    if (detail.outcomeCode case final String outcome)
                      Card(
                          child: ListTile(
                              title: const Text(AppStrings.reportOutcomeTitle),
                              subtitle:
                                  Text(AppStrings.reportOutcome(outcome)))),
                    if (detail.note case final String note)
                      Card(
                          child: ListTile(
                              title: const Text(AppStrings.reportReviewNote),
                              subtitle: Text(note))),
                  ]),
            );
          },
        )),
      );
}

class _ReportForm extends StatefulWidget {
  const _ReportForm({required this.tools});
  final MemberToolsController tools;

  @override
  State<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<_ReportForm> {
  final _description = TextEditingController();
  final _form = GlobalKey<FormState>();
  WebsiteReportReason _reason = WebsiteReportReason.inaccurate;
  WebsiteReport? _lastAttempt;
  bool _concernsOwner = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final description = _description.text.trim();
    final previous = _lastAttempt;
    final requestId = previous != null &&
            previous.description == description &&
            previous.reason == _reason &&
            previous.concernsOwner == _concernsOwner
        ? previous.requestId
        : MemberToolsController.requestId();
    final input = (
      requestId: requestId,
      description: description,
      reason: _reason,
      concernsOwner: _concernsOwner
    );
    setState(() {
      _lastAttempt = input;
      _busy = true;
      _error = null;
    });
    try {
      await widget.tools.submit(input);
      if (mounted) Navigator.of(context).pop(true);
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
          appBar: AppBar(title: const Text(AppStrings.sendFeedback)),
          body: SafeArea(
              child: Form(
            key: _form,
            child: ListView(
                padding: const EdgeInsets.all(AppSizes.page),
                children: [
                  const Text(AppStrings.reportWebsiteTarget),
                  const SizedBox(height: AppSizes.gap),
                  DropdownButtonFormField<WebsiteReportReason>(
                    value: _reason,
                    isExpanded: true,
                    decoration: const InputDecoration(
                        labelText: AppStrings.feedbackTopic),
                    items: [
                      for (final reason in WebsiteReportReason.values)
                        DropdownMenuItem(
                            value: reason,
                            child: Text(AppStrings.reportReason(reason.code)))
                    ],
                    onChanged: _busy
                        ? null
                        : (value) => setState(() => _reason = value ?? _reason),
                  ),
                  const SizedBox(height: AppSizes.gap),
                  TextFormField(
                    controller: _description,
                    enabled: !_busy,
                    minLines: 4,
                    maxLines: 8,
                    maxLength: 4000,
                    decoration: const InputDecoration(
                        labelText: AppStrings.feedbackDetails),
                    validator: (value) => (value?.trim().length ?? 0) < 10
                        ? AppStrings.reportMinDescription
                        : null,
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _concernsOwner,
                    title: const Text(AppStrings.reportConcernsOwner),
                    onChanged: _busy
                        ? null
                        : (value) =>
                            setState(() => _concernsOwner = value ?? false),
                  ),
                  if (_error case final String error) ...[
                    Text(error,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error)),
                    const SizedBox(height: AppSizes.gap),
                  ],
                  FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: const Text(AppStrings.sendFeedback)),
                ]),
          )),
        ),
      );
}
