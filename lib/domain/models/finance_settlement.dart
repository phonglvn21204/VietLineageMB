import 'donation.dart';
import 'donation_operation.dart';
import 'event_finance.dart';

class FinanceSettlementCheck {
  const FinanceSettlementCheck(
      {required this.plan,
      required this.eventEndReached,
      required this.openCampaigns,
      required this.pendingCash,
      required this.pendingExpenses,
      required this.pendingDonations,
      required this.pendingRefunds,
      required this.bankRefundReserved});
  final FinancePlan plan;
  final bool eventEndReached;
  final List<DonationCampaign> openCampaigns;
  final List<FinanceCashReceipt> pendingCash;
  final List<FinanceExpense> pendingExpenses;
  final List<Donation> pendingDonations;
  final List<({int donationId, RefundRequest request})> pendingRefunds;
  final int bankRefundReserved;

  bool get canClose => plan.state == 'FUNDRAISING' && openCampaigns.isEmpty;
  bool get canSettle =>
      plan.state == 'CLOSED' &&
      eventEndReached &&
      openCampaigns.isEmpty &&
      pendingCash.isEmpty &&
      pendingExpenses.isEmpty &&
      pendingDonations.isEmpty &&
      pendingRefunds.isEmpty &&
      bankRefundReserved == 0;
}
