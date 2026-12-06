import 'package:flutter/material.dart';
import '../../../domain/models/event_finance.dart';
import '../../../shared_ui/constants/app_sizes.dart';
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
