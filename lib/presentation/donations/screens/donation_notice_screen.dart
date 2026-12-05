import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_routes.dart';
import '../../../application/donations/donation_notice_controller.dart';
import '../../../domain/models/donation_notice.dart';
import '../../../domain/repositories/donation_notice_repository.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import '../../../shared_ui/widgets/paged_list.dart';

class DonationNoticeScreen extends StatefulWidget {
  const DonationNoticeScreen({super.key, required this.repository});
  final DonationNoticeRepository repository;

  @override
  State<DonationNoticeScreen> createState() => _DonationNoticeScreenState();
}

class _DonationNoticeScreenState extends State<DonationNoticeScreen> {
  late final controller = DonationNoticeController(widget.repository)..open();
  bool _unread = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _open(DonationNotice notice) async {
    final item = await controller.resolve(notice);
    if (!mounted || !controller.active || item == null) return;
    await controller.markRead(notice);
    if (!mounted || !controller.active) return;
    await context.push<void>(AppRoutes.noticeReceipt(item.clanId, item.id));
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
                  Text(controller.unreadCount == null
                      ? AppStrings.donationUnreadUnknown
                      : AppStrings.donationUnreadCount(
                          controller.unreadCount!)),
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
                  OutlinedButton(
                    onPressed: controller.busy ? null : controller.open,
                    child: const Text(AppStrings.donationCheck),
                  ),
                  if (controller.error != null)
                    ErrorRetryView(
                        message: controller.error!, onRetry: controller.open),
                  if (controller.busy) const LoadingView(),
                ],
              ),
              itemBuilder: (context, notice) => Card(
                color: notice.unread ? AppColors.greenSoft : null,
                child: ListTile(
                  title: Text(AppStrings.donationNoticeKind(notice.kind)),
                  subtitle: Text(AppStrings.noticeStatus(notice.status)),
                  onTap: controller.busy ? null : () => _open(notice),
                  trailing: notice.unread
                      ? IconButton(
                          tooltip: AppStrings.read,
                          onPressed: controller.busy
                              ? null
                              : () => controller.markRead(notice),
                          icon: const Icon(Icons.done),
                        )
                      : null,
                ),
              ),
            ),
          ),
        ),
      );
}
