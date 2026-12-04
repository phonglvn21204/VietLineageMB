import 'package:flutter/material.dart';

import '../../../application/donations/donation_overview_controller.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/utils/date_formatter.dart';
import 'campaign_progress.dart';

class CampaignOverviewCard extends StatelessWidget {
  const CampaignOverviewCard(
      {super.key, required this.item, required this.onOpen});
  final CampaignOverview item;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final campaign = item.campaign;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: AppColors.green,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.medium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.volunteer_activism_outlined,
                      color: AppColors.goldSoft),
                  const SizedBox(height: AppSizes.small),
                  Text(campaign.name ?? AppStrings.donationUnknown,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(color: Colors.white)),
                  Text(AppStrings.campaignStatus(campaign.status),
                      style: const TextStyle(color: AppColors.goldSoft)),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSizes.medium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(campaign.purpose ?? AppStrings.none),
                const SizedBox(height: AppSizes.small),
                Text(AppStrings.donationOpens(
                    DateFormatter.eventTime(campaign.opensAt) ??
                        AppStrings.notScheduled)),
                Text(AppStrings.donationCloses(
                    DateFormatter.eventTime(campaign.closesAt) ??
                        AppStrings.notScheduled)),
                const SizedBox(height: AppSizes.medium),
                if (item.summary case final summary?)
                  CampaignProgress(campaign: campaign, summary: summary)
                else
                  Text(item.error ?? AppStrings.donationUnknown),
                const SizedBox(height: AppSizes.small),
                FilledButton(
                  onPressed: onOpen,
                  child: const Text(AppStrings.donationCampaign),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
