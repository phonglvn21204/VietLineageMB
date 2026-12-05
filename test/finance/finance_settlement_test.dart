import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/domain/models/donation.dart';
import 'package:vietlineage_mobile/domain/models/event_finance.dart';
import 'package:vietlineage_mobile/domain/models/finance_settlement.dart';

FinanceSettlementCheck check({
  String state = 'CLOSED',
  bool ended = true,
  int reserved = 0,
  List<DonationCampaign> campaigns = const [],
  List<FinanceCashReceipt> cash = const [],
}) =>
    FinanceSettlementCheck(
      plan: FinancePlan(
        id: 1,
        clanId: 2,
        eventId: 3,
        version: 4,
        budgetRevision: 1,
        name: 'Event',
        purpose: 'Event',
        environment: 'SANDBOX',
        state: state,
        budgetTotal: 100,
        items: const [],
      ),
      eventEndReached: ended,
      openCampaigns: campaigns,
      pendingCash: cash,
      pendingExpenses: const [],
      pendingDonations: const [],
      pendingRefunds: const [],
      bankRefundReserved: reserved,
    );

void main() {
  test('closing requires fundraising and no open campaigns', () {
    const campaign =
        DonationCampaign(id: 1, clanId: 2, version: 1, status: 'OPEN');
    expect(check(state: 'FUNDRAISING').canClose, isTrue);
    final blocked = check(state: 'FUNDRAISING', campaigns: [campaign]);
    expect(blocked.canClose, isFalse);
    expect(check(campaigns: [campaign]).canSettle, isFalse);
    expect(check().canClose, isFalse);
  });

  test('settlement requires closed plan and no outstanding blockers', () {
    const receipt = FinanceCashReceipt(
      id: 1,
      planId: 1,
      version: 1,
      donorId: 2,
      receiptNumber: 'R1',
      state: 'PENDING',
      amount: 100,
      refundedAmount: 0,
      receivedAt: '2026-12-05T08:00:00',
    );
    expect(check().canSettle, isTrue);
    expect(check(ended: false).canSettle, isFalse);
    expect(check(reserved: 1).canSettle, isFalse);
    expect(check(cash: [receipt]).canSettle, isFalse);
    expect(check(state: 'SETTLED').canSettle, isFalse);
  });
}
