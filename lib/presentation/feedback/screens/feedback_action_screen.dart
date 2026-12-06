import 'package:flutter/material.dart';

import '../../../application/member_tools/feedback_action_controller.dart';
import '../../../domain/models/family_graph.dart';
import '../../../domain/models/family_member_detail.dart';
import '../../../domain/models/request_center.dart';
import '../../../domain/repositories/request_center_repository.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';

Future<void> openTargetReport(BuildContext context,
    RequestCenterRepository repository, FeedbackTarget target) async {
  if (!context.mounted || !repository.active) return;
  final sent = await Navigator.of(context).push<bool>(MaterialPageRoute(
    builder: (_) => TargetReportScreen(repository: repository, target: target),
  ));
  if (sent == true && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text(AppStrings.feedbackSent)));
  }
}

Future<void> openMemberSuggestion(BuildContext context,
    RequestCenterRepository repository, int treeId, int memberId) async {
  if (!context.mounted || !repository.active) return;
  final sent = await Navigator.of(context).push<bool>(MaterialPageRoute(
    builder: (_) => MemberSuggestionScreen(
        repository: repository, treeId: treeId, memberId: memberId),
  ));
  if (sent == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.feedbackProposalSent)));
  }
}

Future<void> openRelationshipReport(BuildContext context,
    RequestCenterRepository repository, FamilyGraph graph, int memberId) async {
  if (!context.mounted || !repository.active) return;
  final edges = graph.edges
      .where((edge) =>
          edge.fromMemberId == memberId || edge.toMemberId == memberId)
      .toList();
  final chosen = await showModalBottomSheet<FeedbackTarget>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
              child: Padding(
            padding: const EdgeInsets.all(AppSizes.medium),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(AppStrings.feedbackChooseRelation,
                  style: Theme.of(sheet).textTheme.titleLarge),
              Flexible(
                  child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: edges.length,
                      itemBuilder: (_, index) {
                        final edge = edges[index];
                        final label = AppStrings.feedbackRelationTarget(
                          graph.nodeById(edge.fromMemberId)?.fullName ??
                              AppStrings.memberUnknown,
                          graph.nodeById(edge.toMemberId)?.fullName ??
                              AppStrings.memberUnknown,
                        );
                        return ListTile(
                            title: Text(label),
                            onTap: () => Navigator.pop(
                                sheet,
                                FeedbackTarget.relationship(
                                    graph.treeId, edge.id, label)));
                      })),
            ]),
          )));
  if (chosen != null && context.mounted) {
    await openTargetReport(context, repository, chosen);
  }
}

class TargetReportScreen extends StatefulWidget {
  const TargetReportScreen(
      {super.key, required this.repository, required this.target});
  final RequestCenterRepository repository;
  final FeedbackTarget target;
  @override
  State<TargetReportScreen> createState() => _TargetReportScreenState();
}

class _TargetReportScreenState extends State<TargetReportScreen> {
  late final _controller = FeedbackActionController(widget.repository);
  late String _reason = widget.target.reasons.first;
  final _description = TextEditingController();
  final _form = GlobalKey<FormState>();
  @override
  void dispose() {
    _controller.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_form.currentState?.validate() != true) return;
    final sent = await _controller.submitReport(
        widget.target, _reason, _description.text);
    if (sent && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => PopScope(
          canPop: !_controller.busy,
          child: Scaffold(
            appBar: AppBar(title: const Text(AppStrings.sendFeedback)),
            body: SafeArea(
                child: Form(
                    key: _form,
                    child: ListView(
                      padding: const EdgeInsets.all(AppSizes.medium),
                      children: [
                        Text(widget.target.label,
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: AppSizes.gap),
                        DropdownButtonFormField<String>(
                            value: _reason,
                            isExpanded: true,
                            decoration: const InputDecoration(
                                labelText: AppStrings.feedbackTopic),
                            items: [
                              for (final reason in widget.target.reasons)
                                DropdownMenuItem(
                                    value: reason,
                                    child: Text(AppStrings.reportReason(reason),
                                        overflow: TextOverflow.ellipsis))
                            ],
                            onChanged: _controller.busy
                                ? null
                                : (value) =>
                                    setState(() => _reason = value ?? _reason)),
                        const SizedBox(height: AppSizes.gap),
                        TextFormField(
                            controller: _description,
                            enabled: !_controller.busy,
                            minLines: 4,
                            maxLines: 8,
                            maxLength: 4000,
                            decoration: const InputDecoration(
                                labelText: AppStrings.feedbackDetails),
                            validator: (value) =>
                                (value?.trim().length ?? 0) < 10
                                    ? AppStrings.reportMinDescription
                                    : null),
                        if (_controller.error case final message?)
                          Text(message,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error)),
                        FilledButton(
                            onPressed: _controller.busy ? null : _submit,
                            child: Text(_controller.busy
                                ? AppStrings.loading
                                : AppStrings.sendFeedback)),
                      ],
                    ))),
          )));
}

class MemberSuggestionScreen extends StatefulWidget {
  const MemberSuggestionScreen(
      {super.key,
      required this.repository,
      required this.treeId,
      required this.memberId});
  final RequestCenterRepository repository;
  final int treeId, memberId;
  @override
  State<MemberSuggestionScreen> createState() => _MemberSuggestionScreenState();
}

class _MemberSuggestionScreenState extends State<MemberSuggestionScreen> {
  late final FeedbackActionController _controller;
  @override
  void initState() {
    super.initState();
    _controller = FeedbackActionController(widget.repository)
      ..loadMember(widget.treeId, widget.memberId);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final member = _controller.member;
        return PopScope(
            canPop: !_controller.busy,
            child: Scaffold(
              appBar:
                  AppBar(title: const Text(AppStrings.feedbackProposalTitle)),
              body: SafeArea(
                  child: member == null
                      ? (_controller.busy
                          ? const LoadingView()
                          : ErrorRetryView(
                              message:
                                  _controller.error ?? AppStrings.unknownError,
                              onRetry: () => _controller.loadMember(
                                  widget.treeId, widget.memberId)))
                      : member.archived || member.erasurePending
                          ? const EmptyState(
                              message: AppStrings.feedbackProposalNotAvailable)
                          : _SuggestionForm(
                              member: member, controller: _controller)),
            ));
      });
}

class _SuggestionForm extends StatefulWidget {
  const _SuggestionForm({required this.member, required this.controller});
  final FamilyMemberDetail member;
  final FeedbackActionController controller;
  @override
  State<_SuggestionForm> createState() => _SuggestionFormState();
}

class _SuggestionFormState extends State<_SuggestionForm> {
  late final _name = TextEditingController(text: widget.member.fullName);
  late final _hometown =
      TextEditingController(text: widget.member.hometown ?? '');
  late final _biography =
      TextEditingController(text: widget.member.biography ?? '');
  final _reason = TextEditingController();
  final _form = GlobalKey<FormState>();
  String? _error;
  @override
  void dispose() {
    _name.dispose();
    _hometown.dispose();
    _biography.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_form.currentState?.validate() != true) return;
    final member = widget.member;
    final suggestion = MemberSuggestion(member,
        name: _name.text,
        hometown: _hometown.text,
        biography: _biography.text,
        reason: _reason.text);
    if (!suggestion.valid) {
      setState(() => _error = AppStrings.feedbackProposalNoChange);
      return;
    }
    setState(() => _error = null);
    final before = {
      'fullName': member.fullName,
      'hometown': member.hometown,
      'biography': member.biography
    };
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
              title: const Text(AppStrings.feedbackPreviewChanges),
              content: SingleChildScrollView(
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    for (final entry in suggestion.changes.entries) ...[
                      Text(AppStrings.feedbackField(entry.key),
                          style: Theme.of(dialog).textTheme.titleSmall),
                      Text(
                          '${AppStrings.feedbackCurrentValue}: ${before[entry.key] ?? '—'}'),
                      Text(
                          '${AppStrings.feedbackProposedValue}: ${entry.value ?? '—'}'),
                      const SizedBox(height: AppSizes.small),
                    ],
                    const Text(AppStrings.feedbackProposalPendingHelp),
                  ])),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialog, false),
                    child: const Text(AppStrings.cancel)),
                FilledButton(
                    onPressed: () => Navigator.pop(dialog, true),
                    child: const Text(AppStrings.feedbackSubmitProposal)),
              ],
            ));
    if (confirmed != true || !mounted) return;
    final sent = await widget.controller.submitProposal(suggestion);
    if (sent && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final enabled = !c.busy && !c.uncertain;
    return Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(AppSizes.medium),
          children: [
            const Text(AppStrings.feedbackProposalPendingHelp),
            const SizedBox(height: AppSizes.gap),
            TextFormField(
                controller: _name,
                enabled: enabled,
                maxLength: 255,
                decoration:
                    const InputDecoration(labelText: AppStrings.fullName),
                validator: (value) => value == null || value.trim().isEmpty
                    ? AppStrings.feedbackRequired
                    : null),
            TextFormField(
                controller: _hometown,
                enabled: enabled,
                maxLength: 255,
                decoration: const InputDecoration(
                    labelText: AppStrings.memberHometown)),
            TextFormField(
                controller: _biography,
                enabled: enabled,
                maxLength: 5000,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                    labelText: AppStrings.memberBiography)),
            TextFormField(
                controller: _reason,
                enabled: enabled,
                maxLength: 4000,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                    labelText: AppStrings.feedbackProposalReason),
                validator: (value) => value == null || value.trim().isEmpty
                    ? AppStrings.feedbackRequired
                    : null),
            if (_error ?? c.error case final message?)
              Text(message,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            FilledButton(
                onPressed: enabled ? _submit : null,
                child: Text(c.busy
                    ? AppStrings.loading
                    : AppStrings.feedbackPreviewChanges)),
          ],
        ));
  }
}
