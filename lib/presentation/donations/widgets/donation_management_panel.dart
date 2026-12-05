import 'package:flutter/material.dart';

import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/heritage_bento.dart';
import '../../../shared_ui/widgets/heritage_section_title.dart';

class DonationManagementPanel extends StatelessWidget {
  const DonationManagementPanel({
    super.key,
    required this.onCreate,
    required this.onFunds,
    required this.onTransactions,
    required this.onBank,
    required this.onLedger,
  });

  final VoidCallback onCreate, onFunds, onTransactions, onBank, onLedger;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const HeritageSectionTitle(AppStrings.donationManagement),
              const SizedBox(height: AppSizes.gap),
              FilledButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add),
                label: const Text(AppStrings.campaignCreate),
              ),
              const SizedBox(height: AppSizes.gap),
              HeritageBento(
                minColumnWidth: AppSizes.managementTileMinWidth,
                children: [
                  _Action(
                    icon: Icons.account_balance_wallet_outlined,
                    title: AppStrings.fundManage,
                    onTap: onFunds,
                  ),
                  _Action(
                    icon: Icons.swap_vert,
                    title: AppStrings.bankTransactions,
                    onTap: onTransactions,
                  ),
                  _Action(
                    icon: Icons.account_balance_outlined,
                    title: AppStrings.bankManagement,
                    onTap: onBank,
                  ),
                  _Action(
                    icon: Icons.receipt_long_outlined,
                    title: AppStrings.donationLedger,
                    onTap: onLedger,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.goldSoft,
          foregroundColor: AppColors.green,
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.all(AppSizes.gap),
        ),
        onPressed: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.goldText),
            const SizedBox(height: AppSizes.small),
            Text(title, textAlign: TextAlign.center),
          ],
        ),
      );
}
