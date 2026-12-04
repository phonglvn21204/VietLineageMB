import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_routes.dart';
import '../../../application/events/event_overview.dart';
import '../../../domain/models/event_detail.dart';
import '../../../domain/repositories/event_feature_repository.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/utils/date_formatter.dart';

class EventOverviewCards extends StatelessWidget {
  const EventOverviewCards(
      {super.key,
      required this.repository,
      required this.clanId,
      required this.month,
      required this.owner});
  final EventFeatureRepository repository;
  final int clanId;
  final DateTime month;
  final bool owner;
  @override
  Widget build(BuildContext context) => Column(children: [
        for (final kind in EventOverviewKind.values)
          if (kind != EventOverviewKind.draft || owner)
            _OverviewCard(
                key: ValueKey((kind, month, owner)),
                title: AppStrings.eventOverview(kind.name),
                load: () => loadEventOverview(repository, clanId, month, kind,
                    owner: owner)),
      ]);
}

class _OverviewCard extends StatefulWidget {
  const _OverviewCard({super.key, required this.title, required this.load});
  final String title;
  final Future<List<EventDetail>> Function() load;
  @override
  State<_OverviewCard> createState() => _OverviewCardState();
}

class _OverviewCardState extends State<_OverviewCard> {
  late Future<List<EventDetail>> _future = widget.load();
  Future<void> _show(List<EventDetail> items) async {
    final selected = await showModalBottomSheet<EventDetail>(
        context: context,
        isScrollControlled: true,
        builder: (context) => SafeArea(
            child: FractionallySizedBox(
                heightFactor: .8,
                child: Column(children: [
                  Padding(
                      padding: const EdgeInsets.all(AppSizes.medium),
                      child: Text('${widget.title} · ${items.length}',
                          style: Theme.of(context).textTheme.titleLarge)),
                  Expanded(
                      child: ListView.builder(
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final e = items[index];
                            return ListTile(
                                title: Text(e.name),
                                subtitle: Text(
                                    DateFormatter.eventTime(e.startTime) ??
                                        AppStrings.notScheduled),
                                onTap: () => Navigator.pop(context, e));
                          })),
                ]))));
    if (!mounted || selected == null) return;
    await context
        .push<void>(AppRoutes.eventDetail(selected.clanId, selected.id));
    if (mounted) setState(() => _future = widget.load());
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<EventDetail>>(
      future: _future,
      builder: (context, snapshot) {
        final data = snapshot.data;
        return Card(
            child: ListTile(
                title: Text(widget.title),
                subtitle: snapshot.hasError
                    ? Text(displayError(snapshot.error!))
                    : null,
                trailing: snapshot.connectionState != ConnectionState.done
                    ? const SizedBox.square(
                        dimension: AppSizes.progressSize,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : snapshot.hasError
                        ? IconButton(
                            onPressed: () =>
                                setState(() => _future = widget.load()),
                            icon: const Icon(Icons.refresh))
                        : Text('${data?.length ?? 0}',
                            style: Theme.of(context).textTheme.titleLarge),
                onTap: data == null ||
                        snapshot.connectionState != ConnectionState.done ||
                        snapshot.hasError
                    ? null
                    : () => _show(data)));
      });
}
