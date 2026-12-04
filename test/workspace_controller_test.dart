import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vietlineage_mobile/application/auth/auth_controller.dart';
import 'package:vietlineage_mobile/presentation/workspace/screens/workspace_screen.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

import 'auth_controller_test.dart' show FakeAuth;
import 'events/member_calendar_completion_test.dart'
    show MemberCalendarRepository;

import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/clans/workspace_controller.dart';
import 'package:vietlineage_mobile/domain/models.dart';
import 'package:vietlineage_mobile/domain/repositories.dart';
import 'package:vietlineage_mobile/domain/repositories/event_feature_repository.dart';

class _Clans implements ClanRepository {
  @override
  Future<Clan> clan(int id) async => Clan(id: id, name: 'Clan');
  @override
  Future<PageData<Clan>> clans(int page) async =>
      const PageData([], last: true);
}

class _Trees implements FamilyTreeRepository {
  final calls = <int>[];
  @override
  Future<PageData<FamilyTree>> trees(int clanId, int page) async {
    calls.add(clanId);
    return const PageData([], last: true);
  }
}

class _Events implements EventRepository {
  final calls = <int>[];
  @override
  Future<PageData<ClanEvent>> events(int clanId, int page) async {
    calls.add(clanId);
    return const PageData([], last: true);
  }
}

void main() {
  test('opens clan and avoids redundant legacy event list requests', () async {
    final trees = _Trees();
    final events = _Events();
    final workspace = WorkspaceController(7, _Clans(), trees, events);
    workspace.selectTab(WorkspaceTab.events);
    expect(events.calls, isEmpty);
    await workspace.open();
    expect(workspace.clan?.id, 7);
    expect(trees.calls, isEmpty);
    expect(events.calls, isEmpty);
    workspace.selectTab(WorkspaceTab.events);
    await Future<void>.delayed(Duration.zero);
    workspace.selectTab(WorkspaceTab.events);
    expect(events.calls, isEmpty);
    expect(trees.calls, isEmpty);
    workspace.selectTab(WorkspaceTab.genealogy);
    await Future<void>.delayed(Duration.zero);
    expect(trees.calls, [7]);
    workspace.dispose();
  });

  testWidgets('workspace back returns genealogy and events to clan home',
      (tester) async {
    final workspace = WorkspaceController(7, _Clans(), _Trees(), _Events());
    final auth = AuthController(FakeAuth());
    final events = MemberCalendarRepository();
    events.ownership.complete(false);
    events.monthResult.complete(const PageData([], last: true));
    addTearDown(workspace.dispose);
    addTearDown(auth.dispose);
    await workspace.open();

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: workspace),
        ChangeNotifierProvider.value(value: auth),
        Provider<EventFeatureRepository>.value(value: events),
      ],
      child: const MaterialApp(home: WorkspaceScreen()),
    ));
    await tester.pumpAndSettle();

    workspace.selectTab(WorkspaceTab.genealogy);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(AppBar), matching: find.byTooltip(AppStrings.home)));
    await tester.pumpAndSettle();
    expect(workspace.tab, WorkspaceTab.home);

    workspace.selectTab(WorkspaceTab.events);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(workspace.tab, WorkspaceTab.home);
    expect(find.byTooltip(AppStrings.changeClan), findsOneWidget);
  });
}
