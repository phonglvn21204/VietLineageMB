import 'package:flutter/material.dart';
import '../../../domain/models/event_finance.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/app_section.dart';
import '../../donations/widgets/donation_amount.dart';

class FinanceTotalsCard extends StatelessWidget {
  const FinanceTotalsCard(
      {super.key, required this.title, required this.totals});
  final String title;
  final FinanceTotals totals;

  @override
  Widget build(BuildContext context) => AppSection(title: title, children: [
        DonationAmount(
            label: AppStrings.donationReceived,
            direction: MoneyDirection.income,
            amount: totals.received),
        DonationAmount(
            label: AppStrings.donationRefund,
            direction: MoneyDirection.expense,
            amount: totals.refunded),
        DonationAmount(
            label: AppStrings.financeSpent,
            direction: MoneyDirection.expense,
            amount: totals.spent),
        DonationAmount(
            label: AppStrings.financeReturned,
            direction: MoneyDirection.income,
            amount: totals.returned),
        DonationAmount(
            label: AppStrings.donationReserved, amount: totals.refundReserved),
        DonationAmount(
            label: AppStrings.financeExpenseReserved,
            amount: totals.expenseReserved),
        DonationAmount(
            label: AppStrings.financeAllocationIn,
            direction: MoneyDirection.income,
            amount: totals.allocationIn),
        DonationAmount(
            label: AppStrings.financeAllocationOut,
            direction: MoneyDirection.expense,
            amount: totals.allocationOut),
        DonationAmount(
            label: AppStrings.financeBalance,
            direction: MoneyDirection.net,
            amount: totals.balance),
        DonationAmount(
            label: AppStrings.financeAvailable,
            direction: MoneyDirection.net,
            amount: totals.available),
      ]);
}
