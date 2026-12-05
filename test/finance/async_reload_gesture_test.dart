import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/finance/finance_read_controller.dart';
import 'package:vietlineage_mobile/domain/models/donation.dart';
import 'package:vietlineage_mobile/domain/models/donation_sandbox.dart';
import 'package:vietlineage_mobile/domain/models/event_detail.dart';
import 'package:vietlineage_mobile/domain/models/event_finance.dart';
import 'package:vietlineage_mobile/domain/models/finance_read.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/repositories/event_feature_repository.dart';
import 'package:vietlineage_mobile/domain/repositories/finance_read_repository.dart';
import 'package:vietlineage_mobile/presentation/donations/screens/donation_operations_screen.dart';
import 'package:vietlineage_mobile/presentation/donations/widgets/donation_sandbox_panel.dart';
import 'package:vietlineage_mobile/presentation/events/widgets/event_overview_cards.dart';
import 'package:vietlineage_mobile/presentation/finance/widgets/finance_record_detail.dart';
import 'package:vietlineage_mobile/presentation/finance/widgets/finance_settlement_panel.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';
import '../donations/sandbox_qa_regression_test.dart'
    show FakeSandboxRepository;
import 'finance_settlement_test.dart' show check;

Future<void> open(
    WidgetTester tester, void Function(BuildContext) launch) async {
  await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: Builder(
              builder: (context) => TextButton(
                  onPressed: () => launch(context),
                  child: const Text('Open'))))));
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

class DetailFixture implements FinanceReadRepository {
  int reads = 0;
  @override
  bool get sessionActive => true;

  @override
  Future<FinanceRecordDetail> record(int planId, int id,
      {required bool cash, required bool ownCash}) async {
    if (++reads == 1) throw StateError('fixture');
    return const FinanceRecordDetail(
        cash: FinanceCashReceipt(
            id: 8,
            planId: 1,
            version: 1,
            donorId: 2,
            receiptNumber: 'R-fixture',
            state: 'PENDING',
            amount: 100,
            refundedAmount: 0,
            receivedAt: '2026-12-05T08:00:00'),
        proofIds: []);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class HistoryFixture extends FakeSandboxRepository {
  int reads = 0;

  @override
  Future<PageData<DonationEntry>> history(int id, int page) async {
    if (++reads == 1) throw StateError('fixture');
    return const PageData([], last: true);
  }
}

class OverviewFixture implements EventFeatureRepository {
  int reads = 0;
  bool fail = true;

  Future<PageData<EventDetail>> _read() async {
    reads++;
    if (fail) throw StateError('fixture');
    return const PageData([], last: true);
  }

  @override
  Future<PageData<EventDetail>> month(
          int clanId, int page, String from, String to,
          {String? type, String? status}) =>
      _read();

  @override
  Future<PageData<EventDetail>> allEvents(int clanId, int page,
          {String? type, String? status}) =>
      _read();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('sandbox retry and Check reload without setState Future',
      (tester) async {
    var reads = 0;
    await open(tester, (context) {
      showDonationSandbox(context,
          payment: true,
          load: () async {
            if (++reads == 1) throw StateError('fixture');
            return const SandboxState(enabled: false, attempts: []);
          },
          send: (_) async {},
          retry: () => false);
    });
    await tap(tester, AppStrings.retry);
    await tap(tester, AppStrings.donationCheck);
    expect(reads, 3);
  });

  testWidgets('settlement retry and Check reload', (tester) async {
    var reads = 0;
    await open(tester, (context) {
      showFinanceSettlement(context, () async {
        if (++reads == 1) throw StateError('fixture');
        return check();
      });
    });
    await tap(tester, AppStrings.retry);
    await tester.scrollUntilVisible(find.text(AppStrings.donationCheck), 200,
        scrollable: find.byType(Scrollable).last);
    await tap(tester, AppStrings.donationCheck);
    expect(reads, 3);
  });

  testWidgets('record detail retry reloads', (tester) async {
    final repo = DetailFixture();
    final reader = FinanceReadController(repo, 1, () => true, ownCash: true);
    await open(tester, (context) {
      showFinanceRecord(context, reader, check().plan, 8, cash: true);
    });
    await tap(tester, AppStrings.retry);
    expect(repo.reads, 2);
    expect(find.text('R-fixture'), findsOneWidget);
  });

  testWidgets('refund history retry reloads', (tester) async {
    final repo = HistoryFixture();
    await tester.pumpWidget(
        MaterialApp(home: DonationOperationsScreen(repository: repo, id: 8)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text(AppStrings.refundTransfers), 200,
        scrollable: find.byType(Scrollable).last);
    await tap(tester, AppStrings.refundTransfers);
    await tap(tester, AppStrings.retry);
    expect(repo.reads, 2);
    expect(find.text(AppStrings.refundNoTransfers), findsOneWidget);
  });

  testWidgets('overview refresh icon reloads', (tester) async {
    final repo = OverviewFixture();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: EventOverviewCards(
                    repository: repo,
                    clanId: 2,
                    month: DateTime(2026, 12),
                    owner: false)))));
    await tester.pumpAndSettle();
    final before = repo.reads;
    repo.fail = false;
    await tester.tap(find.byIcon(Icons.refresh).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(repo.reads, before + 1);
  });
}
