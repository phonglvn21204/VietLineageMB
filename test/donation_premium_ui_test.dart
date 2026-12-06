import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/presentation/donations/widgets/donation_amount.dart';
import 'package:vietlineage_mobile/presentation/donations/widgets/donation_management_panel.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_colors.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

void main() {
  test('money direction reflects ledger semantics, not positive magnitude', () {
    const incoming = DonationAmount(
      label: 'Income',
      amount: 100,
      direction: MoneyDirection.income,
    );
    const outgoing = DonationAmount(
      label: 'Expense',
      amount: 100,
      direction: MoneyDirection.expense,
    );
    const unknown = DonationAmount(
      label: 'Unknown',
      amount: null,
      direction: MoneyDirection.income,
    );
    const net = DonationAmount(
      label: 'Net',
      amount: -100,
      direction: MoneyDirection.net,
      dark: true,
    );
    expect(incoming.amountColor, AppColors.success);
    expect(outgoing.amountColor, AppColors.danger);
    expect(unknown.amountColor, AppColors.ink);
    expect(net.amountColor, AppColors.expenseOnDark);
  });

  testWidgets('owner management grid aligns actions and preserves callbacks',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: SingleChildScrollView(
                child: DonationManagementPanel(
                  onCreate: () => calls++,
                  onFunds: () => calls++,
                  onTransactions: () => calls++,
                  onBank: () => calls++,
                  onLedger: () => calls++,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(
      tester.getCenter(find.text(AppStrings.fundManage)).dx,
      lessThan(tester.getCenter(find.text(AppStrings.bankTransactions)).dx),
    );
    for (final label in [
      AppStrings.campaignCreate,
      AppStrings.fundManage,
      AppStrings.bankTransactions,
      AppStrings.bankManagement,
      AppStrings.donationLedger,
    ]) {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
    }
    expect(calls, 5);
    expect(tester.takeException(), isNull);
  });
}
