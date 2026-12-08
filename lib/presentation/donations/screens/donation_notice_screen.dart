import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_routes.dart';
import '../../../application/donations/donation_notice_controller.dart';
import '../../../domain/models/donation_notice.dart';
import '../../../domain/models/donation.dart';
import '../../../domain/repositories/donation_notice_repository.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../../shared_ui/widgets/paged_list.dart';
import '../../../shared_ui/widgets/heritage_section_title.dart';
import '../../../shared_ui/utils/date_formatter.dart';

class DonationNoticeScreen extends StatefulWidget {
  const DonationNoticeScreen(
      {super.key, required this.repository, this.loadCampaign});
  final DonationNoticeRepository repository;
  final Future<DonationCampaign> Function(int clanId, int campaignId)?
      loadCampaign;

  @override
  State<DonationNoticeScreen> createState() => _DonationNoticeScreenState();
}

class _DonationNoticeScreenState extends State<DonationNoticeScreen> {
  late final controller = DonationNoticeController(widget.repository,
      loadCampaign: widget.loadCampaign)
    ..open();
  bool _unread = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _open(DonationNotice notice) async {
    String route;
    if (notice.campaignOpened) {
      final clanId = notice.clanId;
      final campaignId = notice.campaignId;
      if (clanId == null || campaignId == null) return;
      final campaign = await controller.resolveCampaign(clanId, campaignId);
      if (!mounted || !controller.active || campaign == null) return;
      route = AppRoutes.noticeCampaign(clanId, campaignId);
    } else {
      final item = await controller.resolve(notice);
      if (!mounted || !controller.active || item == null) return;
      final refundId = notice.refundRequestId;
      if (refundId != null) {
        route = AppRoutes.donationOperations(item.clanId, item.id,
            refundRequestId: refundId);
      } else {
        route = AppRoutes.noticeReceipt(item.clanId, item.id,
            issueId: notice.issueId);
      }
      if (notice.kind == 'CAMPAIGN_CANCELLED' && item.campaignId != null) {
        final campaign =
            await controller.resolveCampaign(item.clanId, item.campaignId!);
        if (!mounted || !controller.active) return;
        // A former member may still read their private financial history.
        if (campaign != null) {
          route = AppRoutes.noticeCampaign(campaign.clanId, campaign.id);
        }
      }
    }
    await controller.markRead(notice);
    if (!mounted || !controller.active) return;
    await context.push<void>(route);
    if (mounted && controller.active) await controller.open();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppStrings.donationNotices)),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => PagedList<DonationNotice>(
              controller: controller.pages,
              emptyText: AppStrings.donationNoticeEmpty,
              matches: (notice) => !_unread || notice.unread,
              header: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _NoticeHeader(
                    count: controller.unreadCount,
                    onRefresh: controller.busy ? null : controller.open,
                  ),
                  const SizedBox(height: AppSizes.medium),
                  const HeritageSectionTitle(AppStrings.donationNotices),
                  const SizedBox(height: AppSizes.small),
                  Wrap(
                    spacing: AppSizes.small,
                    children: [
                      ChoiceChip(
                        label: const Text(AppStrings.notificationAll),
                        selected: !_unread,
                        onSelected: (_) => setState(() => _unread = false),
                      ),
                      ChoiceChip(
                        label: const Text(AppStrings.notificationUnread),
                        selected: _unread,
                        onSelected: (_) => setState(() => _unread = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.gap),
                  if (controller.error != null)
                    ErrorRetryView(
                        message: controller.error!, onRetry: controller.open),
                  if (controller.busy) const LoadingView(),
                ],
              ),
              itemBuilder: (context, notice) => _NoticeCard(
                notice: notice,
                onOpen: controller.busy ? null : () => _open(notice),
                onRead: controller.busy || !notice.unread
                    ? null
                    : () => controller.markRead(notice),
              ),
            ),
          ),
        ),
      );
}

class _NoticeHeader extends StatelessWidget {
  const _NoticeHeader({required this.count, required this.onRefresh});

  final int? count;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.green,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.large),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: AppColors.goldSoft,
                    foregroundColor: AppColors.green,
                    child: Icon(Icons.notifications_outlined),
                  ),
                  const Spacer(),
                  Flexible(
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.goldLight,
                      ),
                      onPressed: onRefresh,
                      icon: const Icon(Icons.refresh),
                      label: const Text(AppStrings.donationCheck),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.gap),
              Text(
                count == null
                    ? AppStrings.donationUnreadUnknown
                    : AppStrings.donationUnreadCount(count!),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppColors.goldLight,
                    ),
              ),
              const SizedBox(height: AppSizes.small),
              const Text(
                AppStrings.donationNoticeIntro,
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      );
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.notice,
    required this.onOpen,
    required this.onRead,
  });

  final DonationNotice notice;
  final VoidCallback? onOpen, onRead;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        color: notice.unread ? AppColors.greenSoft : AppColors.surface,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.medium),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor:
                      notice.unread ? AppColors.green : AppColors.goldSoft,
                  foregroundColor:
                      notice.unread ? AppColors.goldLight : AppColors.goldText,
                  child: const Icon(Icons.receipt_long_outlined),
                ),
                const SizedBox(width: AppSizes.gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.donationNoticeKind(notice.kind),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSizes.small),
                      Text(
                        DateFormatter.auditTime(notice.createdAt) ??
                            AppStrings.unknownStatus,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: AppSizes.small),
                      Wrap(
                        spacing: AppSizes.small,
                        runSpacing: AppSizes.small,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: notice.unread
                                  ? AppColors.green
                                  : AppColors.goldSoft,
                              borderRadius: BorderRadius.circular(
                                AppSizes.controlRadius,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(AppSizes.small),
                              child: Text(
                                notice.unread
                                    ? AppStrings.notificationUnread
                                    : AppStrings.noticeStatus(notice.status),
                                style: TextStyle(
                                  color: notice.unread
                                      ? Colors.white
                                      : AppColors.goldText,
                                ),
                              ),
                            ),
                          ),
                          if (notice.unread)
                            IconButton(
                              tooltip: AppStrings.read,
                              onPressed: onRead,
                              icon: const Icon(Icons.done),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.goldText),
              ],
            ),
          ),
        ),
      );
}
