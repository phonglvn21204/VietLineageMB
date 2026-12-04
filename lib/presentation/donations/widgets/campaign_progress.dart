import 'package:flutter/material.dart';

import '../../../domain/models/donation.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import 'donation_amount.dart';

class CampaignProgress extends StatelessWidget {
  const CampaignProgress(
      {super.key, required this.campaign, required this.summary});
  final DonationCampaign campaign;
  final DonationSummary summary;

  @override
  Widget build(BuildContext context) {
    final target = campaign.targetAmount;
    final amount = summary.purposeRecordedAmount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DonationAmount(
            label: AppStrings.donationPurposeRecorded, amount: amount),
        if (target == null || target <= 0)
          const Text(AppStrings.donationNoTarget)
        else ...[
          DonationAmount(label: AppStrings.donationTarget, amount: target),
          LinearProgressIndicator(
            value: (amount / target).clamp(0.0, 1.0).toDouble(),
            color: AppColors.green,
            backgroundColor: AppColors.greenSoft,
          ),
          const SizedBox(height: AppSizes.small),
          Text(
              AppStrings.donationProgress((amount * 100 ~/ target).toString())),
        ],
      ],
    );
  }
}
