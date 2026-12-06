import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vietlineage_mobile/application/donations/donation_configuration_controller.dart';
import 'package:vietlineage_mobile/domain/models/donation.dart';
import 'package:vietlineage_mobile/domain/models/donation_configuration.dart';
import 'package:vietlineage_mobile/domain/repositories/donation_configuration_repository.dart';
import 'package:vietlineage_mobile/domain/repositories/event_feature_repository.dart';
import 'package:vietlineage_mobile/presentation/donations/widgets/campaign_configuration_form.dart';
import 'package:vietlineage_mobile/presentation/events/widgets/event_date_field.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

class _Configuration implements DonationConfigurationRepository {
  CampaignInput? saved;

  @override
  int get clanId => 7;
  @override
  bool get sessionActive => true;

  @override
  Future<DonationCampaign> saveCampaign(CampaignInput input,
      {DonationCampaign? original}) async {
    saved = input;
    return const DonationCampaign(
        id: 8, clanId: 7, version: 3, status: 'DRAFT');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Events implements EventFeatureRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

const _startKey = ValueKey('campaign-start-date');
const _endKey = ValueKey('campaign-end-date');

void main() {
  testWidgets('date then time picker preserves Vietnam wall clock and cancel',
      (tester) async {
    DateTime? value = DateTime.utc(2027, 3, 17, 14, 30);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => EventDateField(
            label: AppStrings.campaignStart,
            value: value,
            enabled: true,
            alwaysUse24HourFormat: true,
            onChanged: (date) => setState(() => value = date),
          ),
        ),
      ),
    ));
    await _tap(tester, find.text(AppStrings.campaignStart));
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('18'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    final time = find.byType(TimePickerDialog);
    expect(time, findsOneWidget);
    expect(tester.widget<TimePickerDialog>(time).initialTime,
        const TimeOfDay(hour: 14, minute: 30));
    expect(MediaQuery.of(tester.element(time)).alwaysUse24HourFormat, isTrue);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(value, DateTime.utc(2027, 3, 18, 14, 30));
    expect(find.text('18/03/2027 · 14:30'), findsOneWidget);

    await _tap(tester, find.text(AppStrings.campaignStart));
    await tester.tap(find.text('19'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(TimePickerDialog), matching: find.textContaining(RegExp(r'^cancel
    await tester.pumpAndSettle();
    expect(value, DateTime.utc(2027, 3, 18, 14, 30));
    await _tap(tester, find.byTooltip(AppStrings.clear));
    expect(value, isNull);
  });

  testWidgets('campaign form rejects invalid range and saves exact wire values',
      (tester) async {
    final repo = _Configuration();
    final controller = DonationConfigurationController(repo, _Events())
      ..owner = true
      ..original = const DonationCampaign(
        id: 8,
        clanId: 7,
        version: 2,
        status: 'DRAFT',
        name: 'Fixture',
        opensAt: '2027-03-17T14:30:10',
        closesAt: '2027-03-19T10:00:00',
      );
    addTearDown(controller.dispose);
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
                body: TextButton(
                    onPressed: () => context.push('/campaign'),
                    child: const Text('Open')),
              )),
      GoRoute(
          path: '/campaign',
          builder: (_, __) => Scaffold(
                body: CampaignConfigurationForm(controller: controller),
              )),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await _tap(tester, find.text('Open'));
    final start = find.byKey(_startKey);
    final end = find.byKey(_endKey);
    EventDateField field(Finder finder) {
      return tester.widget<EventDateField>(finder);
    }

    expect(field(start).value, DateTime.utc(2027, 3, 17, 14, 30, 10));
    expect(field(end).value, DateTime.utc(2027, 3, 19, 10));
    field(end).onChanged(DateTime.utc(2027, 3, 17, 13));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.campaignEndAfterStart), findsOneWidget);
    await tester.scrollUntilVisible(find.text(AppStrings.saveEvent), 200);
    await _tap(tester, find.text(AppStrings.saveEvent));
    expect(repo.saved, isNull);
    expect(find.byType(AlertDialog), findsNothing);

    await tester.scrollUntilVisible(start, -200);
    field(start).onChanged(null);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.campaignStartRequired), findsOneWidget);
    field(start).onChanged(DateTime.utc(2027, 3, 18, 9, 45));
    await tester.pumpAndSettle();
    field(end).onChanged(DateTime.utc(2027, 3, 20, 17, 15));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text(AppStrings.saveEvent), 200);
    await _tap(tester, find.text(AppStrings.saveEvent));
    await tester.tap(find.widgetWithText(FilledButton, AppStrings.confirm));
    await tester.pumpAndSettle();
    expect(repo.saved?.opensAt, '2027-03-18T09:45:00');
    expect(repo.saved?.closesAt, '2027-03-20T17:15:00');
    expect(find.text('Open'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
, caseSensitive: false))));
    await tester.pumpAndSettle();
    expect(value, DateTime.utc(2027, 3, 18, 14, 30));
    await _tap(tester, find.byTooltip(AppStrings.clear));
    expect(value, isNull);
  });

  testWidgets('campaign form rejects invalid range and saves exact wire values',
      (tester) async {
    final repo = _Configuration();
    final controller = DonationConfigurationController(repo, _Events())
      ..owner = true
      ..original = const DonationCampaign(
        id: 8,
        clanId: 7,
        version: 2,
        status: 'DRAFT',
        name: 'Fixture',
        opensAt: '2027-03-17T14:30:10',
        closesAt: '2027-03-19T10:00:00',
      );
    addTearDown(controller.dispose);
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
                body: TextButton(
                    onPressed: () => context.push('/campaign'),
                    child: const Text('Open')),
              )),
      GoRoute(
          path: '/campaign',
          builder: (_, __) => Scaffold(
                body: CampaignConfigurationForm(controller: controller),
              )),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await _tap(tester, find.text('Open'));
    final start = find.byKey(_startKey);
    final end = find.byKey(_endKey);
    EventDateField field(Finder finder) {
      return tester.widget<EventDateField>(finder);
    }

    expect(field(start).value, DateTime.utc(2027, 3, 17, 14, 30, 10));
    expect(field(end).value, DateTime.utc(2027, 3, 19, 10));
    field(end).onChanged(DateTime.utc(2027, 3, 17, 13));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.campaignEndAfterStart), findsOneWidget);
    await tester.scrollUntilVisible(find.text(AppStrings.saveEvent), 200);
    await _tap(tester, find.text(AppStrings.saveEvent));
    expect(repo.saved, isNull);
    expect(find.byType(AlertDialog), findsNothing);

    await tester.scrollUntilVisible(start, -200);
    field(start).onChanged(null);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.campaignStartRequired), findsOneWidget);
    field(start).onChanged(DateTime.utc(2027, 3, 18, 9, 45));
    await tester.pumpAndSettle();
    field(end).onChanged(DateTime.utc(2027, 3, 20, 17, 15));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text(AppStrings.saveEvent), 200);
    await _tap(tester, find.text(AppStrings.saveEvent));
    await tester.tap(find.widgetWithText(FilledButton, AppStrings.confirm));
    await tester.pumpAndSettle();
    expect(repo.saved?.opensAt, '2027-03-18T09:45:00');
    expect(repo.saved?.closesAt, '2027-03-20T17:15:00');
    expect(find.text('Open'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
