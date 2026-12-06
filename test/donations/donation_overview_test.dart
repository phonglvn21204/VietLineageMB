import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/donations/donation_overview_controller.dart';
import 'package:vietlineage_mobile/domain/models/donation.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/repositories/donation_repository.dart';

class OverviewRepo implements DonationRepository {
  bool failSummary = false;
  bool enableFunds = false;
  @override
  bool get sessionActive => true;
  @override
  Future<PageData<DonationCampaign>> campaigns(int page) async => PageData([
        DonationCampaign(
            id: page + 1,
            clanId: 1,
            version: 0,
            status: 'OPEN',
            fundAccountVersion: enableFunds && page == 0 ? 1 : null)
      ], last: page == 1);
  @override
  Future<DonationSummary> summary(int id) async {
    if (id == 2 && failSummary) throw StateError('Read failed');
    return const DonationSummary(
        originalReceived: 120,
        completedRefund: 20,
        refundReserved: 10,
        netRecordedReceived: 100,
        purposeRecordedAmount: 70,
        basis: 'RECORDED_RECEIPTS_NOT_BANK_BALANCE');
  }

  @override
  Future<PageData<Donation>> mine(int page) async => PageData([
        Donation(
            id: page + 1,
            clanId: 1,
            version: 0,
            origin: 'MVP_RECORDED',
            status: page == 0 ? 'PENDING' : 'SUCCESS',
            declaredAmount: 500,
            confirmedAmount: page == 0 ? null : 400,
            refundDue: false),
      ], last: page == 1);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('quick donation only offers open campaigns with valid fund version',
      () async {
    final repo = OverviewRepo()..enableFunds = true;
    final c = DonationOverviewController(repo);
    addTearDown(c.dispose);
    expect(c.acceptingCampaigns, isEmpty);
    await c.open();
    expect(c.acceptingCampaigns.map((item) => item.id), [1]);
  });

  test('aggregates only complete net summaries and confirmed personal payments',
      () async {
    final repo = OverviewRepo();
    final c = DonationOverviewController(repo);
    addTearDown(c.dispose);
    await c.open();
    expect(c.campaigns.length, 2);
    expect(c.totalRecorded, 200);
    expect(c.personalPending, 500);
    expect(c.personalRecorded, 400);
    repo.failSummary = true;
    await c.open();
    expect(c.campaigns.length, 2);
    expect(c.totalRecorded, isNull);
    expect(c.campaigns.last.error, isNotNull);
  });
}
