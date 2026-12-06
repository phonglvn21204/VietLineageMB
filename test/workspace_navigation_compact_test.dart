import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/clans/workspace_controller.dart';
import 'package:vietlineage_mobile/presentation/workspace/widgets/workspace_navigation.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_sizes.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

void main() {
  testWidgets('bottom navigation is compact with four working destinations',
      (tester) async {
    WorkspaceTab? selected;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
      bottomNavigationBar: WorkspaceNavigation(
          tab: WorkspaceTab.home, onSelect: (tab) => selected = tab),
    )));
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).height,
        AppSizes.navigationHeight);
    expect(find.byType(NavigationDestination), findsNWidgets(4));
    await tester.tap(find.text(AppStrings.events));
    expect(selected, WorkspaceTab.events);
    expect(tester.takeException(), isNull);
  });
}
