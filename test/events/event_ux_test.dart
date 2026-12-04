import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vietlineage_mobile/application/events/event_form_controller.dart';
import 'package:vietlineage_mobile/application/events/events_controller.dart';
import 'package:vietlineage_mobile/domain/models/event_detail.dart';
import 'package:vietlineage_mobile/domain/models/event_options.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/repositories/event_feature_repository.dart';
import 'package:vietlineage_mobile/presentation/events/screens/event_form_screen.dart';
import 'package:vietlineage_mobile/presentation/events/screens/events_screen.dart';
import 'package:vietlineage_mobile/presentation/events/widgets/event_filters.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';
import 'package:vietlineage_mobile/shared_ui/theme/app_theme.dart';

class UxRepository implements EventFeatureRepository {
  final requests = <({String? type, String? status})>[];
  int saves = 0;

  @override
  Future<bool> isOwner(int clanId) async => true;

  @override
  Future<PageData<EventPlace>> places(int clanId, int page) async =>
      const PageData([], last: true);

  @override
  Future<PageData<EventDetail>> month(
    int clanId,
    int page,
    String from,
    String to, {
    String? type,
    String? status,
  }) async {
    requests.add((type: type, status: status));
    return const PageData([], last: true);
  }

  @override
  Future<EventDetail> save(int clanId, EventInput input,
      {EventDetail? original}) async {
    saves++;
    throw StateError('Invalid form must not save');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _app(Widget home, double scale) => MaterialApp(
      theme: appTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: home,
    );

void _size(WidgetTester tester, double width) {
  tester.view.physicalSize = Size(width, 568);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  for (final width in [320.0, 393.0]) {
    for (final scale in [1.0, 2.5]) {
      testWidgets('filter draft, cancel, apply and reset: $width / $scale',
          (tester) async {
        _size(tester, width);
        final repo = UxRepository();
        final controller = EventsController(7, repo);
        addTearDown(controller.dispose);
        await controller.open();
        final selected = controller.month;
        controller.selectDay(selected);
        controller.search('Tên dài');
        await tester.pumpWidget(_app(
          Scaffold(
            body: ListenableBuilder(
              listenable: controller,
              builder: (context, _) =>
                  EventFilterLauncher(controller: controller),
            ),
          ),
          scale,
        ));
        Future<void> open() async {
          await _tap(
              tester,
              find.text(controller.filterCount == 0
                  ? AppStrings.eventFiltersTitle
                  : AppStrings.activeFilters(controller.filterCount)));
        }

        void choose(int index, String value) {
          final dropdown = tester.widget<DropdownButton<String>>(
              find.byType(DropdownButton<String>).at(index));
          dropdown.onChanged!(value);
        }

        await open();
        choose(0, 'OTHER');
        await tester.pumpAndSettle();
        choose(1, 'PUBLISHED');
        await tester.pumpAndSettle();
        expect(repo.requests.length, 1);
        expect(controller.type, isNull);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(controller.type, isNull);
        expect(repo.requests.length, 1);
        await open();
        expect(
            tester
                .widget<DropdownButton<String>>(
                    find.byType(DropdownButton<String>).first)
                .value,
            '');
        choose(0, 'OTHER');
        await tester.pumpAndSettle();
        choose(1, 'PUBLISHED');
        await tester.pumpAndSettle();
        await _tap(tester, find.text(AppStrings.applyFilters));
        expect(repo.requests.length, 2);
        expect(repo.requests.last, (type: 'OTHER', status: 'PUBLISHED'));
        expect(controller.filterCount, 2);
        expect(controller.month, selected);
        expect(controller.selectedDay, selected);
        expect(controller.query, 'Tên dài');
        await open();
        await _tap(tester, find.text(AppStrings.resetFilters));
        expect(repo.requests.length, 2);
        expect(controller.filterCount, 2);
        await _tap(tester, find.text(AppStrings.applyFilters));
        expect(repo.requests.length, 3);
        expect(repo.requests.last, (type: null, status: null));
        expect(controller.filterCount, 0);
        expect(tester.takeException(), isNull);
      });

      testWidgets('form field errors and focus: $width / $scale',
          (tester) async {
        _size(tester, width);
        final repo = UxRepository();
        final controller = EventFormController(7, repo);
        addTearDown(controller.dispose);
        await controller.open();
        await tester.pumpWidget(_app(
          ChangeNotifierProvider.value(
            value: controller,
            child: const EventFormScreen(),
          ),
          scale,
        ));
        await _tap(tester, find.text(AppStrings.publish));
        final name = find.byType(TextField).first;
        expect(tester.widget<TextField>(name).decoration?.errorText,
            AppStrings.invalidEventName);
        expect(tester.widget<TextField>(name).focusNode?.hasFocus, isTrue);
        expect(find.text(AppStrings.publishMember), findsOneWidget);
        expect(find.text(AppStrings.publishStart), findsOneWidget);
        expect(tester.getTopLeft(name).dy, greaterThanOrEqualTo(0));
        expect(tester.getTopLeft(name).dy, lessThan(568));
        expect(repo.saves, 0);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('empty search and applied filter can be cleared', (tester) async {
    _size(tester, 393);
    final repo = UxRepository();
    await tester.pumpWidget(_app(
      Provider<EventFeatureRepository>.value(
        value: repo,
        child: const Scaffold(body: EventsScreen(clanId: 7)),
      ),
      1,
    ));
    await tester.pumpAndSettle();
    await _tap(tester, find.widgetWithText(ChoiceChip, AppStrings.listMode));
    await tester.enterText(find.byType(TextField), 'Không có');
    await tester.pumpAndSettle();
    final clear = find.text(AppStrings.clearSearch);
    await tester.ensureVisible(clear);
    expect(find.text(AppStrings.noMatchingEvents), findsOneWidget);
    await _tap(tester, clear);
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text,
        isEmpty);
    await tester.ensureVisible(find.text(AppStrings.eventFiltersTitle));
    await _tap(tester, find.text(AppStrings.eventFiltersTitle));
    tester
        .widget<DropdownButton<String>>(
            find.byType(DropdownButton<String>).first)
        .onChanged!('OTHER');
    await tester.pumpAndSettle();
    await _tap(tester, find.text(AppStrings.applyFilters));
    await tester.ensureVisible(find.text(AppStrings.clearFilters));
    expect(find.text(AppStrings.noMatchingEvents), findsOneWidget);
    await _tap(tester, find.text(AppStrings.clearFilters));
    expect(repo.requests.last, (type: null, status: null));
    expect(tester.takeException(), isNull);
  });

  test('validation retains existing field-specific business rules', () async {
    final controller = EventFormController(7, UxRepository());
    addTearDown(controller.dispose);
    await controller.open();
    controller.edit(nextName: 'Lễ giỗ');
    controller.setMember(const EventMember(1, 'Member',
        lifeStatus: 'ALIVE', treeId: 1, archived: false));
    controller.setPlace(
        const EventPlace(2, 'Place', clanId: 7, visibility: 'PRIVATE'));
    controller.setDate(DateTime.utc(2027), isEnd: true);
    final errors = controller.validationErrors(true);
    expect(errors[EventFormField.member], AppStrings.aliveMember);
    expect(errors[EventFormField.start], AppStrings.publishStart);
    expect(errors[EventFormField.end], AppStrings.invalidEnd);
    expect(errors[EventFormField.place], AppStrings.locationPrivate);
  });
}
