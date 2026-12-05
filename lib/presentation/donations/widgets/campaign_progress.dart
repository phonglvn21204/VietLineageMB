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
            label: AppStrings.donationPurposeRecorded,
            direction: MoneyDirection.net,
            amount: amount),
        if (target == null || target <= 0)
          const Text(AppStrings.donationNoTarget)
        else ...[
          DonationAmount(label: AppStrings.donationTarget, amount: target),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSizes.small),
            child: LinearProgressIndicator(
              minHeight: AppSizes.small,
              value: (amount / target).clamp(0.0, 1.0).toDouble(),
              color: AppColors.goldText,
              backgroundColor: AppColors.goldSoft,
            ),
          ),
          const SizedBox(height: AppSizes.small),
          Text(
              AppStrings.donationProgress((amount * 100 ~/ target).toString())),
        ],
      ],
    );
  }
}
