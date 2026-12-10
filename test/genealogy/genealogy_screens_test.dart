import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vietlineage_mobile/application/genealogy/kinship_controller.dart';
import 'package:vietlineage_mobile/application/genealogy/member_detail_controller.dart';
import 'package:vietlineage_mobile/application/genealogy/member_search_controller.dart';
import 'package:vietlineage_mobile/application/genealogy/tree_graph_controller.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/branch_graph.dart';
import 'package:vietlineage_mobile/domain/models/family_graph.dart';
import 'package:vietlineage_mobile/domain/models/family_member_detail.dart';
import 'package:vietlineage_mobile/domain/models/family_tree.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/repositories/genealogy_repository.dart';
import 'package:vietlineage_mobile/presentation/genealogy/screens/family_tree_graph_screen.dart';
import 'package:vietlineage_mobile/presentation/genealogy/screens/kinship_lookup_screen.dart';
import 'package:vietlineage_mobile/presentation/genealogy/screens/member_detail_screen.dart';
import 'package:vietlineage_mobile/presentation/genealogy/screens/member_search_screen.dart';
import 'package:vietlineage_mobile/presentation/genealogy/widgets/member_evidence_tab.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';
import 'package:vietlineage_mobile/shared_ui/theme.dart';

class _FakeGenealogyRepository implements GenealogyRepository {
  List<FamilyBranchMarker> markers = const [];
  FamilyGraph? overviewGraph;
  BranchGraphSlice? expansion;
  BranchGraphSlice? memberExpansion;
  AppFailure? branchFailure;
  final branchCalls = <(int, int)>[];
  final memberCalls = <(BranchMemberKey, int, int)>[];
  int fullCalls = 0;
  int overviewCalls = 0;

  /// Replaces the default kinship answer when a test needs other wording.
  List<KinshipRelation>? kinshipRelations;

  /// The tree's own way of addressing relatives, as BE stores it.
  String? treeVocabulary, treeJuniorAddress;

  static const _sampleGraph = FamilyGraph(
    treeId: 3,
    version: 2,
    focusMemberId: 1,
    direction: GraphDirection.family,
    depth: 3,
    nodes: [
      FamilyGraphNode(
        id: 1,
        fullName: 'Nguyễn Văn Tổ',
        gender: 'MALE',
        lifeStatus: 'DECEASED',
        birthYear: 1930,
      ),
      FamilyGraphNode(
        id: 2,
        fullName: 'Trần Thị Cụ',
        gender: 'FEMALE',
        lifeStatus: 'DECEASED',
        birthYear: 1934,
      ),
      FamilyGraphNode(
        id: 3,
        fullName: 'Nguyễn Văn Hậu',
        gender: 'MALE',
        lifeStatus: 'ALIVE',
        birthYear: 1962,
      ),
    ],
    edges: [
      FamilyGraphEdge(
        id: 10,
        version: 1,
        fromMemberId: 1,
        toMemberId: 2,
        type: 'SPOUSE',
        partnershipState: 'ACTIVE',
      ),
      FamilyGraphEdge(
        id: 11,
        version: 1,
        fromMemberId: 1,
        toMemberId: 3,
        type: 'PARENT_CHILD',
        kind: 'BIOLOGICAL',
        role: 'FATHER',
      ),
    ],
    limitReached: false,
    hasMore: false,
    completeness: 'COMPLETE',
  );

  @override
  Future<FamilyTree> tree(int treeId) async => FamilyTree(
        id: 3,
        clanId: 1,
        name: 'Gia phả Họ Nguyễn',
        description: 'Chi trưởng Nghệ An',
        kinshipVocabulary: treeVocabulary,
        kinshipJuniorAddress: treeJuniorAddress,
      );

  @override
  Future<FamilyGraph> graph(
    int treeId, {
    int? focusMemberId,
    GraphDirection direction = GraphDirection.family,
    int depth = 3,
    int maxNodes = 500,
    int maxEdges = 1000,
    bool includeArchived = false,
  }) async {
    fullCalls++;
    return _sampleGraph;
  }

  @override
  Future<BranchGraphSlice> branchOverview(
    int treeId, {
    int? afterRootId,
    int? expectedVersion,
  }) async {
    overviewCalls++;
    return BranchGraphSlice(
        graph: overviewGraph ?? _sampleGraph, markers: markers);
  }

  @override
  Future<BranchGraphSlice> branchGraph(
    int treeId,
    int branchId, {
    required int expectedVersion,
  }) async {
    branchCalls.add((branchId, expectedVersion));
    final failure = branchFailure;
    if (failure != null) throw failure;
    return expansion!;
  }

  @override
  Future<BranchGraphSlice> expandBranchMember(
    int treeId,
    BranchMemberKey key, {
    required int afterRelationshipId,
    required int expectedVersion,
  }) async {
    memberCalls.add((key, afterRelationshipId, expectedVersion));
    return memberExpansion!;
  }

  @override
  Future<MemberSearchPageData> searchMembers(
    int treeId, {
    String query = '',
    int page = 0,
    int size = 20,
    String? gender,
    String? lifeStatus,
    bool includeArchived = false,
  }) async {
    return const MemberSearchPageData(
      items: [
        MemberSearchItem(
          id: 3,
          fullName: 'Nguyễn Văn Hậu',
          gender: 'MALE',
          birthYear: 1962,
          lifeStatus: 'ALIVE',
          hometown: 'Nghệ An',
        ),
      ],
      pageNumber: 0,
      last: true,
      totalElements: 1,
    );
  }

  /// Optional override for member detail tests.
  FamilyMemberDetail? customMember;

  @override
  Future<FamilyMemberDetail> member(int treeId, int memberId) async {
    if (customMember != null) {
      return customMember!;
    }
    return const FamilyMemberDetail(
      id: 3,
      version: 4,
      familyTreeId: 3,
      fullName: 'Nguyễn Văn Hậu',
      gender: 'MALE',
      lifeStatus: 'ALIVE',
      visibility: 'MEMBERS_ONLY',
      hometown: 'Nghệ An',
      biography: 'Chi trưởng đời thứ 2.',
      generationLevel: 2,
      birthDate: GenealogyDateValue(
        calendar: 'SOLAR',
        precision: 'DAY',
        qualifier: 'EXACT',
        year: 1962,
        month: 5,
        day: 19,
      ),
    );
  }

  @override
  Future<KinshipResult> kinship(
    int treeId, {
    required int fromMemberId,
    required int toMemberId,
    String? vocabulary,
    String? juniorAddress,
  }) async {
    return KinshipResult(
      treeId: treeId,
      graphVersion: 2,
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      mode: 'FAMILY',
      status: 'FOUND',
      kinshipVocabulary: vocabulary ?? 'NORTHERN',
      kinshipJuniorAddress: juniorAddress ?? 'CHAU',
      relations: kinshipRelations ??
          const [
            KinshipRelation(
              type: 'PARENT_CHILD',
              fromCallsTo: 'Bố',
              toCallsFrom: 'Con trai',
              fromToDescription: 'Cha ruột',
              toFromDescription: 'Con trai ruột',
              paths: [
                KinshipPath(
                  fromMembers: [3, 1],
                  toMembers: [1],
                  edgeIds: [11],
                  temporalState: 'DEFINITELY_ACTIVE',
                ),
              ],
            ),
          ],
      pathNodes: _sampleGraph.nodes,
      limitReached: false,
    );
  }

  @override
  Future<PageData<SourceEvidence>> evidence(
    int treeId, {
    int? memberId,
    int page = 0,
  }) async {
    return const PageData([
      SourceEvidence(
        id: 21,
        version: 1,
        memberId: 3,
        title: 'Bản gia phả chép tay 1985',
        description: 'Ghi nhận đời thứ 2 chi trưởng',
        sourceType: 'DOCUMENT',
        visibility: 'MEMBERS_ONLY',
        fileState: 'VERIFIED',
      ),
    ], last: true);
  }

  @override
  Future<EvidenceDownloadLink> evidenceDownloadUrl(
    int treeId,
    int evidenceId,
  ) async {
    return const EvidenceDownloadLink(
      url: 'https://storage.example.com/file.pdf',
      httpMethod: 'GET',
    );
  }
}

Future<void> _pumpSized(
  WidgetTester tester,
  Widget child, {
  double width = 393,
  double textScale = 1.0,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = Size(width, 840);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: Size(width, 840),
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: appTheme(),
        home: child,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Picks the founder as person B and runs the lookup; person A is preset.
Future<void> _lookUpKinshipWithFounder(WidgetTester tester) async {
  await tester.tap(find.text(AppStrings.selectMemberPrompt));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Nguyễn Văn Tổ'));
  await tester.pumpAndSettle();

  final lookupBtn = find.descendant(
    of: find.byType(Card),
    matching: find.text(AppStrings.kinshipLookupAction),
  );
  await tester.ensureVisible(lookupBtn);
  await tester.pumpAndSettle();
  await tester.tap(lookupBtn);
  await tester.pumpAndSettle();
}

void main() {
  for (final width in [320.0, 393.0]) {
    for (final scale in [1.0, 2.5]) {
      testWidgets(
        'tree graph screen switches diagram & generation list at $width dp, scale $scale',
        (tester) async {
          final repo = _FakeGenealogyRepository();
          final controller = TreeGraphController(1, 3, repo)..open();
          await _pumpSized(
            tester,
            ChangeNotifierProvider.value(
              value: controller,
              child: const FamilyTreeGraphScreen(),
            ),
            width: width,
            textScale: scale,
          );
          expect(find.text('Gia phả Họ Nguyễn'), findsOneWidget);
          expect(find.text('Nguyễn Văn Tổ'), findsOneWidget);

          final listToggle = find.text(AppStrings.graphModeList);
          await tester.ensureVisible(listToggle);
          await tester.pumpAndSettle();
          await tester.tap(listToggle);
          await tester.pumpAndSettle();
          expect(find.text(AppStrings.generationTitle(1)), findsOneWidget);
          final listScrollable = find.descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          );
          await tester.scrollUntilVisible(
            find.text(AppStrings.generationTitle(2)),
            200,
            scrollable: listScrollable.first,
          );
          expect(find.text(AppStrings.generationTitle(2)), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('member detail displays info, family links and evidence tab',
      (tester) async {
    final repo = _FakeGenealogyRepository();
    final controller = MemberDetailController(1, 3, 3, repo)..open();
    await _pumpSized(
      tester,
      ChangeNotifierProvider.value(
        value: controller,
        child: const MemberDetailScreen(),
      ),
    );
    expect(find.text('Nguyễn Văn Hậu'), findsAtLeastNWidgets(1));
    expect(find.text('Nghệ An'), findsOneWidget);
    final verticalList = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Nguyễn Văn Tổ'),
      200,
      scrollable: verticalList.first,
    );
    expect(find.text('Nguyễn Văn Tổ'), findsOneWidget);

    await tester.tap(find.text(AppStrings.memberTabEvidence));
    await tester.pumpAndSettle();
    expect(find.text('Bản gia phả chép tay 1985'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('kinship lookup starts from the tree own way of addressing', () async {
    // Opened from a tree set to southern wording with "Con" for juniors.
    final repo = _FakeGenealogyRepository()
      ..treeVocabulary = 'SOUTHERN'
      ..treeJuniorAddress = 'CON';
    final controller = KinshipController(3, repo, initialFromMemberId: 3);
    addTearDown(controller.dispose);
    await controller.open();
    expect(controller.vocabulary, 'SOUTHERN');
    expect(controller.juniorAddress, 'CON');
  });

  test('kinship lookup keeps a choice made before the tree loads', () async {
    final repo = _FakeGenealogyRepository()..treeVocabulary = 'SOUTHERN';
    final controller = KinshipController(3, repo, initialFromMemberId: 3);
    addTearDown(controller.dispose);
    final opening = controller.open();
    controller.setVocabulary('CENTRAL');
    await opening;
    expect(controller.vocabulary, 'CENTRAL');
  });

  testWidgets('kinship lookup calculates bidirectional Vietnamese titles',
      (tester) async {
    final repo = _FakeGenealogyRepository();
    final controller = KinshipController(3, repo, initialFromMemberId: 3)
      ..open();
    await _pumpSized(
      tester,
      ChangeNotifierProvider.value(
        value: controller,
        child: const KinshipLookupScreen(),
      ),
    );
    expect(find.text('Nguyễn Văn Hậu'), findsOneWidget);
    await _lookUpKinshipWithFounder(tester);

    await tester.scrollUntilVisible(
      find.text('Bố'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Bố'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Con trai'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Con trai'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('member search lists matches at 320 dp', (tester) async {
    final repo = _FakeGenealogyRepository();
    final searchController = MemberSearchController(3, repo)..search();
    await _pumpSized(
      tester,
      ChangeNotifierProvider.value(
        value: searchController,
        child: const MemberSearchScreen(clanId: 1, treeId: 3),
      ),
      width: 320,
    );
    expect(find.text('Nguyễn Văn Hậu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('member detail tabs stay readable on the green app bar',
      (tester) async {
    final repo = _FakeGenealogyRepository();
    final controller = MemberDetailController(1, 3, 3, repo)..open();
    await _pumpSized(
      tester,
      ChangeNotifierProvider.value(
        value: controller,
        child: const MemberDetailScreen(),
      ),
    );

    Color? labelColor(String label) => tester
        .widget<RichText>(
          find.descendant(
            of: find.widgetWithText(Tab, label),
            matching: find.byType(RichText),
          ),
        )
        .text
        .style
        ?.color;

    expect(labelColor(AppStrings.memberTabOverview), Colors.white);
    expect(labelColor(AppStrings.memberTabEvidence), Colors.white70);
  });

  testWidgets('ancestor and descendant filters wait for a centre member',
      (tester) async {
    final repo = _FakeGenealogyRepository();
    final controller = TreeGraphController(1, 3, repo)..open();
    await _pumpSized(
      tester,
      ChangeNotifierProvider.value(
        value: controller,
        child: const FamilyTreeGraphScreen(),
      ),
    );

    ChoiceChip chip(String label) =>
        tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label));
    bool depthEnabled() => tester
        .widget<PopupMenuButton<int>>(find.byType(PopupMenuButton<int>))
        .enabled;

    expect(chip(AppStrings.graphModeDiagram).showCheckmark, isFalse);
    await controller.setBranchMode(false);
    await tester.pumpAndSettle();
    expect(chip(AppStrings.graphDirectionAncestors).onSelected, isNull);
    expect(chip(AppStrings.graphDirectionDescendants).onSelected, isNull);
    expect(depthEnabled(), isFalse);
    expect(find.text(AppStrings.graphScopeHint), findsOneWidget);

    await controller.focusOn(3);
    await tester.pumpAndSettle();
    expect(chip(AppStrings.graphDirectionAncestors).onSelected, isNotNull);
    expect(chip(AppStrings.graphDirectionDescendants).onSelected, isNotNull);
    expect(depthEnabled(), isTrue);
    expect(find.text(AppStrings.graphScopeHint), findsNothing);

    await controller.setDirection(GraphDirection.ancestors);
    await controller.focusOn(null);
    await tester.pumpAndSettle();
    expect(controller.direction, GraphDirection.family);
    expect(chip(AppStrings.graphDirectionAncestors).onSelected, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('opens a bounded overview and only fetches the tapped branch',
      (tester) async {
    const key = (memberId: 4, kind: BranchExpansionKind.children);
    const first = FamilyBranchMarker(
      id: 21,
      name: 'Chi trưởng',
      rootMemberId: 2,
      expandable: false,
    );
    const second = FamilyBranchMarker(
      id: 22,
      name: 'Chi thứ',
      rootMemberId: 3,
      expandable: true,
    );
    final repo = _FakeGenealogyRepository()
      ..markers = const [first, second]
      // The server may reach this child through a spouse's root in the same
      // overview and already include the other parent's connecting edge.
      ..overviewGraph = FamilyGraph(
        treeId: 3,
        version: 2,
        direction: GraphDirection.descendants,
        depth: 2,
        nodes: [
          ..._FakeGenealogyRepository._sampleGraph.nodes,
          const FamilyGraphNode(id: 4, fullName: 'Nguyễn Văn An'),
        ],
        edges: [
          ..._FakeGenealogyRepository._sampleGraph.edges,
          const FamilyGraphEdge(
              id: 12,
              version: 1,
              fromMemberId: 2,
              toMemberId: 4,
              type: 'PARENT_CHILD'),
        ],
        limitReached: false,
        hasMore: false,
        completeness: 'SCOPE_COMPLETE',
      )
      ..expansion = const BranchGraphSlice(
        branchId: 21,
        markers: [first],
        continuations: {key: 0},
        graph: FamilyGraph(
          treeId: 3,
          version: 2,
          direction: GraphDirection.descendants,
          depth: 2,
          nodes: [
            FamilyGraphNode(id: 2, fullName: 'Trần Thị Cụ'),
            FamilyGraphNode(id: 4, fullName: 'Nguyễn Văn An'),
          ],
          edges: [
            FamilyGraphEdge(
              id: 12,
              version: 1,
              fromMemberId: 2,
              toMemberId: 4,
              type: 'PARENT_CHILD',
            ),
          ],
          limitReached: false,
          hasMore: false,
          completeness: 'SCOPE_COMPLETE',
        ),
      )
      ..memberExpansion = const BranchGraphSlice(
        markers: [],
        expansion: BranchMemberExpansion(key: key, afterRelationshipId: 0),
        graph: FamilyGraph(
          treeId: 3,
          version: 2,
          direction: GraphDirection.descendants,
          depth: 1,
          nodes: [
            FamilyGraphNode(id: 4, fullName: 'Nguyễn Văn An'),
            FamilyGraphNode(id: 5, fullName: 'Nguyễn Văn Bình'),
          ],
          edges: [
            FamilyGraphEdge(
                id: 13,
                version: 1,
                fromMemberId: 4,
                toMemberId: 5,
                type: 'PARENT_CHILD'),
          ],
          limitReached: false,
          hasMore: false,
          completeness: 'SCOPE_COMPLETE',
        ),
      );
    final controller = TreeGraphController(1, 3, repo)..open();
    addTearDown(controller.dispose);
    await _pumpSized(
      tester,
      ChangeNotifierProvider.value(
        value: controller,
        child: const FamilyTreeGraphScreen(),
      ),
    );
    expect(repo.overviewCalls, 1);
    expect(repo.fullCalls, 0);
    expect(repo.branchCalls, isEmpty);
    expect(controller.graph?.nodeById(4), isNull);
    expect(find.text(second.name), findsOneWidget);

    final chip = find.widgetWithText(FilterChip, first.name);
    final inline = find.widgetWithText(
        ActionChip, AppStrings.graphBranchAction(first.name, false));
    expect(inline.hitTestable(), findsOneWidget);
    await tester.tap(inline);
    await tester.pumpAndSettle();
    expect(repo.branchCalls, [(21, 2)]);
    expect(controller.graph?.nodeById(4)?.fullName, 'Nguyễn Văn An');
    expect(controller.graph?.nodes.length, 4);
    expect(controller.graph?.edges.length, 3);
    expect(tester.widget<FilterChip>(chip).selected, isTrue);
    expect(controller.isBranchOpen(22), isFalse);
    expect(controller.branchAnchorMemberId, first.rootMemberId);
    expect(repo.fullCalls, 0);

    await controller.expandBranchMember(4, BranchExpansionKind.children);
    await tester.pumpAndSettle();
    expect(repo.memberCalls, [(key, 0, 2)]);
    expect(controller.graph?.nodeById(5), isNotNull);
    expect(
        controller.canExpandMember(4, BranchExpansionKind.children), isFalse);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(controller.graph?.nodeById(4), isNull);
    expect(controller.graph?.nodeById(5), isNull);
    expect(find.text(second.name), findsOneWidget);
    expect(repo.branchCalls, [(21, 2)]);
    expect(tester.takeException(), isNull);
  });

  test('refreshes the overview on version conflict and clears denied slices',
      () async {
    const marker = FamilyBranchMarker(
      id: 21,
      name: 'Chi trưởng',
      rootMemberId: 1,
      expandable: true,
    );
    final repo = _FakeGenealogyRepository()
      ..markers = const [marker]
      ..branchFailure =
          const BranchGraphConflict(AppStrings.branchGraphChanged);
    final controller = TreeGraphController(1, 3, repo);
    addTearDown(controller.dispose);
    await controller.open();
    await controller.toggleBranch(marker);
    expect(repo.overviewCalls, 2);
    expect(controller.branchError, AppStrings.branchGraphChanged);
    expect(controller.isBranchOpen(21), isFalse);

    repo.branchFailure = const BranchGraphAccessFailure(AppStrings.forbidden);
    await controller.toggleBranch(marker);
    expect(controller.graph, isNull);
    expect(controller.branchMarkers, isEmpty);
    expect(controller.error, AppStrings.forbidden);
  });

  testWidgets('kinship result does not repeat a title as its description',
      (tester) async {
    final repo = _FakeGenealogyRepository()
      ..kinshipRelations = const [
        KinshipRelation(
          type: 'PARENT_CHILD',
          fromCallsTo: 'cha',
          toCallsFrom: 'con',
          fromToDescription: 'Cha',
          toFromDescription: 'con',
        ),
      ];
    final controller = KinshipController(3, repo, initialFromMemberId: 3)
      ..open();
    await _pumpSized(
      tester,
      ChangeNotifierProvider.value(
        value: controller,
        child: const KinshipLookupScreen(),
      ),
    );
    await _lookUpKinshipWithFounder(tester);

    await tester.scrollUntilVisible(
      find.text('con'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('cha'), findsOneWidget);
    expect(find.text('Cha'), findsNothing);
    expect(find.text('con'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'member detail labels year-only dates as Năm sinh / Năm mất cleanly at 320 dp 2.0x',
      (tester) async {
    final repo = _FakeGenealogyRepository()
      ..customMember = const FamilyMemberDetail(
        id: 1,
        version: 2,
        familyTreeId: 3,
        fullName: 'Trần Văn Đức',
        gender: 'MALE',
        lifeStatus: 'DECEASED',
        visibility: 'MEMBERS_ONLY',
        hometown: 'Đà Nẵng',
        birthDate: GenealogyDateValue(
          calendar: 'SOLAR',
          precision: 'YEAR',
          qualifier: 'EXACT',
          year: 1950,
        ),
        deathDate: GenealogyDateValue(
          calendar: 'SOLAR',
          precision: 'YEAR',
          qualifier: 'EXACT',
          year: 2020,
        ),
      );
    final controller = MemberDetailController(1, 3, 1, repo)..open();
    await _pumpSized(
      tester,
      ChangeNotifierProvider.value(
        value: controller,
        child: const MemberDetailScreen(),
      ),
      width: 320,
      textScale: 2.0,
    );

    expect(find.text(AppStrings.memberBirthYear), findsOneWidget);
    expect(find.text(AppStrings.memberDeathYear), findsOneWidget);
    expect(find.text(AppStrings.memberBirthDate), findsNothing);
    expect(find.text(AppStrings.memberDeathDate), findsNothing);
    expect(find.text('1950'), findsOneWidget);
    expect(find.text('2020'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('member evidence tab catches failed external URL launch cleanly',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MemberEvidenceTab(
            items: const [
              SourceEvidence(
                id: 9,
                version: 1,
                title: 'Gia phả chữ Nôm',
                sourceUrl: 'ftp://unsupported.example.com/file',
                visibility: 'MEMBERS_ONLY',
              ),
            ],
            hasMore: false,
            loadingMore: false,
            onLoadMore: () {},
            onFetchDownloadUrl: (_) async => null,
            onRefresh: () async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RefreshIndicator), findsOneWidget);
    await tester.tap(find.text(AppStrings.evidenceOpenLink));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.evidenceOpenFailed), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('member search clear button resets query and keeps pull refresh',
      (tester) async {
    final repo = _FakeGenealogyRepository();
    final searchController = MemberSearchController(3, repo)..search();
    await _pumpSized(
      tester,
      ChangeNotifierProvider.value(
        value: searchController,
        child: const MemberSearchScreen(clanId: 1, treeId: 3),
      ),
    );

    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(find.byTooltip(AppStrings.clearSearchTooltip), findsNothing);

    await tester.enterText(find.byType(TextField), 'Đức');
    await tester.pump();
    expect(find.byTooltip(AppStrings.clearSearchTooltip), findsOneWidget);

    await tester.tap(find.byTooltip(AppStrings.clearSearchTooltip));
    await tester.pumpAndSettle();
    expect(find.byTooltip(AppStrings.clearSearchTooltip), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
