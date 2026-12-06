import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/presentation/events/widgets/event_detail_tabs.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

void main() {
  testWidgets('owner can switch directly between event finance tabs',
      (tester) async {
    var refreshes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EventDetailTabs(
            owner: true,
            information: const Text('event information fixture'),
            financeBuilder: (owner, tab, select) => Column(
              children: [
                Text('finance tab $tab owner $owner'),
                TextButton(
                  onPressed: () => select(2),
                  child: const Text('open expense fixture'),
                ),
              ],
            ),
            onReturnToInformation: () async {
              refreshes++;
            },
          ),
        ),
      ),
    );
    expect(find.text('event information fixture'), findsOneWidget);
    await tester.tap(find.text(AppStrings.financePlan));
    await tester.pumpAndSettle();
    expect(find.text('finance tab 0 owner true'), findsOneWidget);
    await tester.tap(find.text('open expense fixture'));
    await tester.pumpAndSettle();
    expect(find.text('finance tab 2 owner true'), findsOneWidget);
    final tabBar = tester.widget<TabBar>(find.byType(TabBar));
    expect(tabBar.controller!.index, 3);
    final information = find.text(AppStrings.eventInformationTab);
    await tester.ensureVisible(information);
    await tester.pumpAndSettle();
    await tester.tap(information);
    await tester.pumpAndSettle();
    expect(find.text('event information fixture'), findsOneWidget);
    expect(refreshes, 1);
  });

  testWidgets('member cash tab keeps the own-cash label', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EventDetailTabs(
            owner: false,
            information: const SizedBox.shrink(),
            financeBuilder: (owner, tab, select) =>
                Text('finance tab $tab owner $owner'),
            onReturnToInformation: () async {},
          ),
        ),
      ),
    );
    expect(find.text(AppStrings.financeCashTab), findsNothing);
    final cash = find.text(AppStrings.financeMyCash);
    await tester.ensureVisible(cash);
    await tester.pumpAndSettle();
    await tester.tap(cash);
    await tester.pumpAndSettle();
    expect(find.text('finance tab 1 owner false'), findsOneWidget);
  });
}
