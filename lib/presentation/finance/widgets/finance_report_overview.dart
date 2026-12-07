import 'package:flutter/material.dart';
import '../../../domain/models/event_finance.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../../../shared_ui/constants/app_colors.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../donations/widgets/donation_amount.dart';

class FinanceReportOverview extends StatelessWidget {
  const FinanceReportOverview({super.key, required this.report});

  final FinanceReport report;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DonationAmount(
              label: AppStrings.financeBalance,
              direction: MoneyDirection.net,
              amount: report.balance,
              prominent: true,
              dark: true),
          const SizedBox(height: AppSizes.small),
          DonationAmount(
              label: AppStrings.donationReceived,
              direction: MoneyDirection.income,
              amount: report.totalReceived,
              prominent: true),
          DonationAmount(
              label: AppStrings.financeSpent,
              direction: MoneyDirection.expense,
              amount: report.totalSpent,
              prominent: true),
        ],
      );
}

class FinanceBudgetCoverageCard extends StatelessWidget {
  const FinanceBudgetCoverageCard({super.key, required this.report});

  final FinanceReport report;

  @override
  Widget build(BuildContext context) {
    // Match Web budget-status.ts, including allocations between events.
    final net = report.totalReceived -
        report.totalRefunded +
        report.bank.allocationIn +
        report.cash.allocationIn -
        report.bank.allocationOut -
        report.cash.allocationOut;
    final difference = net - report.budgetTotal;
    final sufficient = difference >= 0;
    final color = sufficient ? AppColors.success : AppColors.danger;
    final status = difference < 0
        ? AppStrings.financeBudgetShortfall(donationMoney(-difference))
        : difference > 0
            ? AppStrings.financeBudgetSurplus(donationMoney(difference))
            : AppStrings.financeBudgetCovered;
    final ratio = report.budgetTotal > 0
        ? (net / report.budgetTotal).clamp(0.0, 1.0).toDouble()
        : 1.0;
    return Card(
      color: sufficient ? AppColors.greenSoft : AppColors.dangerSoft,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(AppStrings.financeBudgetCoverage,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSizes.small),
            Text(status,
                style: TextStyle(color: color, fontWeight: FontWeight.w600)),
            const SizedBox(height: AppSizes.gap),
            LinearProgressIndicator(
              value: ratio,
              color: color,
              semanticsLabel: AppStrings.financeBudgetCoverage,
            ),
            const SizedBox(height: AppSizes.gap),
            DonationAmount(
                label: AppStrings.financeNetCollected,
                amount: net,
                direction: MoneyDirection.net),
            DonationAmount(
                label: AppStrings.financeBudget, amount: report.budgetTotal),
          ],
        ),
      ),
    );
  }
}
