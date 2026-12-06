import 'package:flutter/material.dart';

import '../../../application/member_tools/request_center_controller.dart';
import '../../../domain/models/request_center.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/feedback_views.dart';

class RequestCenterBody extends StatefulWidget {
  const RequestCenterBody(
      {super.key,
      required this.center,
      required this.onCompose,
      this.targetError});
  final RequestCenterController center;
  final VoidCallback? onCompose;
  final String? targetError;
  @override
  State<RequestCenterBody> createState() => _RequestCenterBodyState();
}

class _RequestCenterBodyState extends State<RequestCenterBody> {
  int _tab = 0, _tree = 0;
  String _query = '', _status = '';

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.center,
        builder: (context, _) {
          final c = widget.center;
          final tab = _tab == 2 && !c.queueAllowed ? 0 : _tab;
          final tree = c.trees.any((t) => t.id == _tree) ? _tree : 0;
          final statuses = tab == 1
              ? const [
                  '',
                  'PENDING',
                  'APPROVED',
                  'REJECTED',
                  'CANCELLED',
                  'DRAFT'
                ]
              : const ['', 'PENDING', 'REVIEWING', 'RESOLVED', 'REJECTED'];
          final status = statuses.contains(_status) ? _status : '';
          final reports = (tab == 2 ? c.queue : c.mine)
              .where((item) => c.reportMatches(item, _query, status))
              .toList();
          final proposals = c.proposals
              .where((item) => c.proposalMatches(item, _query, status, tree))
              .toList();
          final error = tab == 0
              ? c.reportsError
              : tab == 1
                  ? c.proposalsError
                  : c.queueError;
          final count = tab == 1 ? proposals.length : reports.length;
          return RefreshIndicator(
            onRefresh: c.open,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSizes.medium),
              itemCount:
                  1 + (c.loading || error != null || count == 0 ? 1 : count),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Card(
                            color: AppColors.goldSoft,
                            child: Padding(
                              padding: const EdgeInsets.all(AppSizes.gap),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(AppStrings.feedbackTwoWays,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium),
                                    const SizedBox(height: AppSizes.tiny),
                                    const Text(AppStrings.feedbackTwoWaysHelp),
                                  ]),
                            )),
                        Wrap(spacing: AppSizes.small, children: [
                          _Metric(AppStrings.feedbackWaiting, c.waitingCount),
                          _Metric(AppStrings.feedbackResolved, c.resolvedCount),
                          if (c.queueAllowed)
                            _Metric(
                                AppStrings.feedbackClan,
                                c.loading || c.queueError != null
                                    ? null
                                    : c.queue
                                        .where((item) => item.waiting)
                                        .length),
                        ]),
                        if (c.queueError != null && !c.queueAllowed)
                          Text(c.queueError!,
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error)),
                        const SizedBox(height: AppSizes.small),
                        Wrap(spacing: AppSizes.small, children: [
                          for (final item in [
                            (0, AppStrings.feedbackMine),
                            (1, AppStrings.feedbackProposals),
                            if (c.queueAllowed) (2, AppStrings.feedbackClan)
                          ])
                            ChoiceChip(
                                label: Text(item.$2),
                                selected: tab == item.$1,
                                onSelected: (_) => setState(() {
                                      _tab = item.$1;
                                      _status = '';
                                    })),
                        ]),
                        const SizedBox(height: AppSizes.small),
                        TextField(
                            onChanged: (value) =>
                                setState(() => _query = value),
                            decoration: const InputDecoration(
                                hintText: AppStrings.feedbackSearch,
                                prefixIcon: Icon(Icons.search))),
                        const SizedBox(height: AppSizes.small),
                        DropdownButtonFormField<String>(
                            value: status,
                            isExpanded: true,
                            items: [
                              for (final value in statuses)
                                DropdownMenuItem(
                                    value: value,
                                    child: Text(value.isEmpty
                                        ? AppStrings.feedbackAllStatuses
                                        : tab == 1
                                            ? AppStrings.feedbackProposalStatus(
                                                value)
                                            : AppStrings.reportStatus(value))),
                            ],
                            onChanged: (value) =>
                                setState(() => _status = value ?? '')),
                        if (tab == 1 && c.trees.isNotEmpty) ...[
                          const SizedBox(height: AppSizes.small),
                          DropdownButtonFormField<int>(
                              value: tree,
                              isExpanded: true,
                              items: [
                                const DropdownMenuItem(
                                    value: 0,
                                    child: Text(AppStrings.feedbackAllTrees)),
                                for (final t in c.trees)
                                  DropdownMenuItem(
                                      value: t.id,
                                      child: Text(t.name,
                                          overflow: TextOverflow.ellipsis)),
                              ],
                              onChanged: (value) =>
                                  setState(() => _tree = value ?? 0)),
                        ],
                        if (tab == 0) ...[
                          const SizedBox(height: AppSizes.gap),
                          FilledButton(
                              onPressed: widget.onCompose,
                              child: const Text(AppStrings.sendFeedback)),
                          if (widget.targetError case final message?)
                            Text(message,
                                style: TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.error)),
                        ],
                        const SizedBox(height: AppSizes.gap),
                      ]);
                }
                if (c.loading) return const LoadingView();
                if (error != null) {
                  return ErrorRetryView(message: error, onRetry: c.open);
                }
                if (count == 0) {
                  return Card(
                      child: Padding(
                    padding: const EdgeInsets.all(AppSizes.large),
                    child: Column(children: [
                      const Icon(Icons.inbox_outlined, size: 40),
                      const SizedBox(height: AppSizes.gap),
                      Text(
                          _query.isNotEmpty || status.isNotEmpty
                              ? AppStrings.feedbackNoMatch
                              : tab == 0
                                  ? AppStrings.noReports
                                  : tab == 1
                                      ? AppStrings.feedbackNoProposals
                                      : AppStrings.feedbackNoClanReports,
                          style: Theme.of(context).textTheme.titleMedium,
                          textAlign: TextAlign.center),
                      if (tab == 1)
                        const Text(AppStrings.feedbackProposalPendingHelp,
                            textAlign: TextAlign.center),
                    ]),
                  ));
                }
                return tab == 1
                    ? _ProposalCard(item: proposals[index - 1])
                    : _ReportCard(item: reports[index - 1]);
              },
            ),
          );
        },
      );
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);
  final String label;
  final int? value;
  @override
  Widget build(BuildContext context) =>
      Chip(label: Text('$label  ${value ?? '—'}'));
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.item});
  final FeedbackReport item;
  @override
  Widget build(BuildContext context) => Card(
          child: ExpansionTile(
        title: Text(AppStrings.reportNumber(item.id)),
        subtitle: Text([
          item.subject,
          if (item.targetType != null)
            AppStrings.feedbackTargetType(item.targetType!),
          AppStrings.reportStatus(item.status),
          DateFormatter.eventTime(item.submittedAt)
        ].whereType<String>().join(' · ')),
        children: [
          ListTile(
              title: Text(item.description ?? AppStrings.feedbackRedacted),
              subtitle: item.reason == null
                  ? null
                  : Text(AppStrings.reportReason(item.reason!))),
          if (item.outcome != null)
            ListTile(
                title: const Text(AppStrings.reportOutcomeTitle),
                subtitle: Text(AppStrings.reportOutcome(item.outcome!))),
          if (item.note != null)
            ListTile(
                title: const Text(AppStrings.reportReviewNote),
                subtitle: Text(item.note!)),
        ],
      ));
}

class _ProposalCard extends StatelessWidget {
  const _ProposalCard({required this.item});
  final FeedbackProposal item;
  @override
  Widget build(BuildContext context) => Card(
          child: ExpansionTile(
        title: Text(item.title),
        subtitle: Text(
            '${AppStrings.feedbackProposalNumber(item.id)} · ${AppStrings.feedbackProposalStatus(item.status)}'),
        children: [
          if (item.description != null)
            ListTile(
                title: const Text(AppStrings.feedbackProposalReason),
                subtitle: Text(item.description!)),
          if (item.values.isNotEmpty) ...[
            const Padding(
                padding: EdgeInsets.all(AppSizes.small),
                child: Text(AppStrings.feedbackProposalHistoricalHelp)),
            for (final entry in item.values.entries)
              ListTile(
                  title: Text(AppStrings.feedbackField(entry.key)),
                  subtitle: Text(entry.value ?? '—')),
          ],
        ],
      ));
}
