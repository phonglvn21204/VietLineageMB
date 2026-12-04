import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/domain/models/donation.dart';
import 'package:vietlineage_mobile/domain/repositories/donation_repository.dart';
import 'package:vietlineage_mobile/presentation/donations/screens/campaign_screen.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';
import 'package:vietlineage_mobile/shared_ui/theme/app_theme.dart';

class CampaignFixture implements DonationRepository {
  int calls = 0;
  @override
  int get clanId => 1;
  @override
  int get userId => 2;
  @override
  bool get sessionActive => true;

  @override
  Future<DonationCampaign> campaign(int id) async => DonationCampaign(
        id: id,
        clanId: clanId,
        version: 3,
        status: 'OPEN',
        name: 'Đóng góp cho sự kiện dòng họ',
        purpose: 'Mục đích đóng góp',
        fundAccountVersion: 5,
        targetAmount: 120000,
      );

  @override
  Future<DonationSummary> summary(int id) async => const DonationSummary(
        originalReceived: 100000,
        completedRefund: 0,
        refundReserved: 0,
        netRecordedReceived: 100000,
        purposeRecordedAmount: 100000,
        basis: 'MVP_RECORDED',
      );

  @override
  Future<Donation> create(int campaignId, DonationInput input) async {
    calls++;
    throw StateError('Unexpected write');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

bool _verticalScroll(Widget widget) =>
    widget is Scrollable && widget.axisDirection == AxisDirection.down;

void main() {
  for (final width in [320.0, 393.0]) {
    for (final scale in [1.0, 2.5]) {
      testWidgets('campaign form width=$width textScale=$scale',
          (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 780);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repository = CampaignFixture();
        await tester.pumpWidget(MaterialApp(
          theme: appTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: CampaignScreen(repository: repository, id: 8),
        ));
        await tester.pumpAndSettle();
        final input = find.byKey(const ValueKey('donation-amount'));
        final scrollable = find.byWidgetPredicate(_verticalScroll);
        await tester.scrollUntilVisible(input, 120, scrollable: scrollable);
        await tester.ensureVisible(input);
        await tester.pumpAndSettle();
        expect(input.hitTestable(), findsOneWidget);
        await tester.showKeyboard(input);
        tester.view.viewInsets = const FakeViewPadding(bottom: 260);
        addTearDown(tester.view.resetViewInsets);
        await tester.enterText(input, '0');
        await tester.pumpAndSettle();
        final submit =
            find.widgetWithText(FilledButton, AppStrings.donationCreate);
        await tester.scrollUntilVisible(submit, 120, scrollable: scrollable);
        await tester.ensureVisible(submit);
        await tester.pumpAndSettle();
        expect(submit.hitTestable(), findsOneWidget);
        await tester.tap(submit);
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.donationAmountInvalid), findsOneWidget);
        expect(repository.calls, 0);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
