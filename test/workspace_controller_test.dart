import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/clans/workspace_controller.dart';
import 'package:vietlineage_mobile/domain/models.dart';
import 'package:vietlineage_mobile/domain/repositories.dart';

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
}
