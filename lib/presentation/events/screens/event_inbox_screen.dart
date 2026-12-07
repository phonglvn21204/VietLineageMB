import 'dart:async';
import '../../../shared_ui/constants/app_assets.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/widgets/workspace_heading.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_routes.dart';
import '../widgets/event_preferences.dart';
import 'package:provider/provider.dart';
import '../../../application/events/event_inbox_controller.dart';
import '../../../domain/models/event_reminder.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import '../../../shared_ui/widgets/paged_list.dart';

class EventInboxScreen extends StatefulWidget {
  const EventInboxScreen({super.key});

  @override
  State<EventInboxScreen> createState() => _EventInboxScreenState();
}

class _EventInboxScreenState extends State<EventInboxScreen> {
  final _searchField = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchField.dispose();
    super.dispose();
  }

  String _filter = '';
  int _clanId = 0;
  bool _oldest = false;
  String _noticeDay(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return AppStrings.unknownStatus;
    final day = date.isUtc ? date.toUtc().add(const Duration(hours: 7)) : date;
    return '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}/${day.year}';
  }

  Future<void> _open(BuildContext context, EventInboxController controller,
      EventNotice notice) async {
    final event = await controller.resolve(notice);
    if (event == null || !context.mounted || !controller.active) return;
    final navigation =
        context.push<Object?>(AppRoutes.eventDetail(event.clanId, event.id));
    if (notice.status == 'SENT') {
      unawaited(controller.read(notice.id));
    }
    await navigation;
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<EventInboxController>();
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.inbox)),
      body: SafeArea(
          child: Column(children: [
        if (controller.error != null)
          Padding(
            padding: const EdgeInsets.all(AppSizes.medium),
            child: Text(controller.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        Expanded(
            child: ListenableBuilder(
          listenable: controller.pages,
          builder: (context, _) {
            final pages = controller.pages;
            final clanId =
                controller.availableClans.any((clan) => clan.id == _clanId)
                    ? _clanId
                    : 0;
            bool matches(EventNotice notice) => controller.matches(notice,
                query: _query, filter: _filter, clanId: clanId);
            return PagedList<EventNotice>(
              controller: controller.pages,
              emptyText: _filter.isNotEmpty || _query.isNotEmpty || clanId != 0
                  ? AppStrings.notificationNoMatch
                  : AppStrings.noNotices,
              matches: matches,
              compare: (a, b) {
                final first = DateTime.tryParse(a.createdAt);
                final second = DateTime.tryParse(b.createdAt);
                final result = first != null && second != null
                    ? first.compareTo(second)
                    : a.createdAt.compareTo(b.createdAt);
                return _oldest ? result : -result;
              },
              groupKey: (notice) => _noticeDay(notice.createdAt),
              groupHeader: (context, day) => Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSizes.small),
                child: Text(day, style: Theme.of(context).textTheme.titleSmall),
              ),
              emptyBuilder: pages.items.isEmpty &&
                      _filter.isEmpty &&
                      _query.isEmpty &&
                      clanId == 0
                  ? (_) => Card(
                          child: Padding(
                        padding: const EdgeInsets.all(AppSizes.large),
                        child: Column(children: [
                          const Icon(Icons.notifications_off_outlined,
                              size: 40),
                          const SizedBox(height: AppSizes.gap),
                          Text(AppStrings.notificationEmptyTitle,
                              style: Theme.of(context).textTheme.titleLarge,
                              textAlign: TextAlign.center),
                          const SizedBox(height: AppSizes.small),
                          const Text(AppStrings.notificationEmptyHint,
                              textAlign: TextAlign.center),
                          OutlinedButton(
                              onPressed: () =>
                                  context.go(AppRoutes.clansForEvents),
                              child: const Text(
                                  AppStrings.notificationViewCalendar)),
                        ]),
                      ))
                  : null,
              header: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const WorkspaceHeading(
                    title: AppStrings.noticesTitle,
                    description: AppStrings.noticesSubtitle,
                    icon: AppAssets.noticesIcon,
                  ),
                  const SizedBox(height: AppSizes.gap),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.volunteer_activism_outlined),
                      title: const Text(AppStrings.donationNotices),
                      subtitle: const Text(AppStrings.donationNoticeIntro),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () =>
                          context.push<void>(AppRoutes.donationNotices),
                    ),
                  ),
                  const SizedBox(height: AppSizes.gap),
                  DropdownButtonFormField<int>(
                    value: clanId,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(
                          value: 0,
                          child: Text(AppStrings.notificationAllClans)),
                      for (final clan in controller.availableClans)
                        DropdownMenuItem(
                            value: clan.id,
                            child: Text(clan.name,
                                overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (value) => setState(() => _clanId = value ?? 0),
                  ),
                  const SizedBox(height: AppSizes.small),
                  DropdownButtonFormField<bool>(
                    value: _oldest,
                    items: const [
                      DropdownMenuItem(
                          value: false,
                          child: Text(AppStrings.notificationNewest)),
                      DropdownMenuItem(
                          value: true,
                          child: Text(AppStrings.notificationOldest)),
                    ],
                    onChanged: (value) =>
                        setState(() => _oldest = value ?? false),
                  ),
                  const SizedBox(height: AppSizes.small),
                  TextField(
                    controller: _searchField,
                    onChanged: (text) => setState(() => _query = text),
                    decoration: InputDecoration(
                      hintText: AppStrings.notificationSearch,
                      prefixIcon: const Icon(AppAssets.searchIcon),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: AppStrings.clearSearch,
                              icon: const Icon(AppAssets.clearSearchIcon),
                              onPressed: () {
                                _searchField.clear();
                                setState(() => _query = '');
                              },
                            ),
                    ),
                  ),
                  const SizedBox(height: AppSizes.small),
                  Wrap(
                    spacing: AppSizes.small,
                    children: [
                      for (final entry in [
                        (
                          '',
                          AppStrings.notificationCount(
                              AppStrings.notificationAll,
                              pages.items.length,
                              pages.last)
                        ),
                        (
                          'unread',
                          AppStrings.notificationCount(
                              AppStrings.notificationUnread,
                              controller.unreadCount,
                              pages.last)
                        ),
                        ('read', AppStrings.notificationRead),
                        for (final type in EventPreference.types)
                          (type, AppStrings.eventType(type)),
                      ])
                        ChoiceChip(
                          label: Text(entry.$2),
                          selected: _filter == entry.$1,
                          onSelected: (_) => setState(() => _filter = entry.$1),
                        ),
                    ],
                  ),
                  Text(AppStrings.notificationShown(
                      pages.items.where(matches).length, pages.items.length)),
                  if (!pages.last && !pages.loading)
                    const Text(AppStrings.notificationPartial),
                  if (controller.lookupFailed)
                    const Text(AppStrings.notificationLookupFailed),
                  if (controller.unreadCount > 0)
                    TextButton.icon(
                      onPressed: controller.busy || pages.loading
                          ? null
                          : controller.readLoaded,
                      icon: const Icon(Icons.done_all),
                      label: Text(pages.last
                          ? AppStrings.notificationMarkAll
                          : AppStrings.notificationMarkLoaded),
                    ),
                  Card(
                    child: ExpansionTile(
                      title: const Text(AppStrings.notificationPreferences),
                      children: [EventPreferences(controller: controller)],
                    ),
                  ),
                ],
              ),
              itemBuilder: (context, notice) => Card(
                  color: notice.status == 'SENT' ? AppColors.greenSoft : null,
                  child: ListTile(
                    onTap: controller.busy
                        ? null
                        : () => _open(context, controller, notice),
                    leading: Icon(notice.status == 'READ'
                        ? AppAssets.noticeReadIcon
                        : AppAssets.notificationsIcon),
                    title: Text(
                      controller.titleFor(notice),
                      style: notice.status == 'SENT'
                          ? const TextStyle(fontWeight: FontWeight.w700)
                          : null,
                    ),
                    subtitle: Text([
                      controller.clanName(notice),
                      if (controller.eventFor(notice) case final event?)
                        AppStrings.eventType(event.type),
                      DateFormatter.eventTime(notice.createdAt),
                      AppStrings.noticeStatus(notice.status)
                    ].whereType<String>().join(' · ')),
                    trailing: notice.status == 'SENT'
                        ? IconButton(
                            tooltip: AppStrings.read,
                            onPressed:
                                controller.busy || controller.marking(notice.id)
                                    ? null
                                    : () => controller.read(notice.id),
                            icon: const Icon(AppAssets.markNoticeReadIcon))
                        : null,
                  )),
            );
          },
        )),
      ])),
    );
  }
}
