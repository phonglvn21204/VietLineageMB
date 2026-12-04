import 'package:flutter/material.dart';

import '../../../application/donations/campaign_controller.dart';
import '../../../domain/models/donation.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/app_section.dart';

class CampaignActions extends StatelessWidget {
  const CampaignActions({super.key, required this.controller});
  final CampaignController controller;

  String _label(CampaignAction action) => switch (action) {
        CampaignAction.open => AppStrings.campaignOpen,
        CampaignAction.close => AppStrings.campaignClose,
        CampaignAction.cancel => AppStrings.campaignCancel,
      };

  Future<void> _confirm(BuildContext context, CampaignAction action) async {
    final original = controller.campaign;
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _CampaignConfirm(action: action, title: _label(action)),
    );
    if (!context.mounted ||
        reason == null ||
        !identical(original, controller.campaign)) {
      return;
    }
    await controller.manage(action, reason: reason);
  }

  @override
  Widget build(BuildContext context) {
    final campaign = controller.campaign!;
    final missing = campaign.purpose == null ||
        campaign.cancellationRules == null ||
        campaign.supportContact == null ||
        campaign.opensAt == null ||
        campaign.fundAccountVersion == null;
    return AppSection(
      title: AppStrings.campaignManage,
      children: [
        if (campaign.status == 'DRAFT' && missing)
          const Text(AppStrings.campaignOpenMissing),
        if (controller.managementBlocked)
          const Text(AppStrings.donationReviewVersion),
        for (final action in CampaignAction.values)
          if (action.allows(campaign.status))
            OutlinedButton(
              onPressed: controller.canManage(action) &&
                      !(action == CampaignAction.open && missing)
                  ? () => _confirm(context, action)
                  : null,
              child: Text(_label(action)),
            ),
      ],
    );
  }
}

class _CampaignConfirm extends StatefulWidget {
  const _CampaignConfirm({required this.action, required this.title});
  final CampaignAction action;
  final String title;

  @override
  State<_CampaignConfirm> createState() => _CampaignConfirmState();
}

class _CampaignConfirmState extends State<_CampaignConfirm> {
  final _reason = TextEditingController();
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(widget.action == CampaignAction.cancel
                    ? AppStrings.campaignCancelNotice
                    : AppStrings.campaignConfirmNotice),
                if (widget.action == CampaignAction.cancel) ...[
                  const SizedBox(height: AppSizes.small),
                  TextFormField(
                    controller: _reason,
                    maxLength: 2000,
                    decoration: const InputDecoration(
                        labelText: AppStrings.campaignCancelReason),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? AppStrings.campaignCancelReasonInvalid
                        : null,
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (_form.currentState!.validate()) {
                Navigator.pop(context, _reason.text.trim());
              }
            },
            child: const Text(AppStrings.confirm),
          ),
        ],
      );
}
