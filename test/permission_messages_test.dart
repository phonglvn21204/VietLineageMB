import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vietlineage_mobile/api_client/api_error.dart';
import 'package:vietlineage_mobile/domain/models/donation.dart';
import 'package:vietlineage_mobile/domain/models/donation_operation.dart';
import 'package:vietlineage_mobile/domain/models/event_detail.dart';
import 'package:vietlineage_mobile/domain/models/event_options.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/repositories/donation_repository.dart';
import 'package:vietlineage_mobile/domain/repositories/event_feature_repository.dart';
import 'package:vietlineage_mobile/presentation/donations/screens/campaign_screen.dart';
import 'package:vietlineage_mobile/presentation/donations/screens/donation_list_screen.dart';
import 'package:vietlineage_mobile/presentation/donations/screens/donation_operations_screen.dart';
import 'package:vietlineage_mobile/presentation/events/screens/events_screen.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';
import 'package:vietlineage_mobile/shared_ui/theme/app_theme.dart';

class _Donations implements DonationRepository {
  _Donations(this.cause);
  final Object cause;
  @override
  int get clanId => 1;
  @override
  int get userId => 2;
  @override
  bool get sessionActive => true;
  @override
  Future<bool> isOwner() async => throw cause;
  @override
  Future<PageData<DonationCampaign>> campaigns(int page) async =>
      const PageData([], last: true);
  @override
  Future<PageData<Donation>> mine(int page) async =>
      const PageData([], last: true);
  @override
  Future<DonationCampaign> campaign(int id) async => DonationCampaign(
      id: id,
      clanId: 1,
      version: 3,
      status: 'OPEN',
      name: 'Đợt',
      purpose: 'Mục đích',
      fundAccountVersion: 5,
      targetAmount: 120000);
  @override
  Future<DonationSummary> summary(int id) async => const DonationSummary(
      originalReceived: 0,
      completedRefund: 0,
      refundReserved: 0,
      netRecordedReceived: 0,
      purposeRecordedAmount: 0,
      basis: 'MVP_RECORDED');
  @override
  Future<Donation> detail(int id) async => Donation(
      id: id,
      clanId: 1,
      version: 1,
      origin: 'MVP_RECORDED',
      status: 'CONFIRMED',
      declaredAmount: 1000,
      refundDue: false,
      donorId: 9);
  @override
  Future<PageData<RefundRequest>> refunds(int id, int page) async =>
      const PageData([], last: true);
  @override
  Future<PageData<DonationEntry>> history(int id, int page) async =>
      const PageData([], last: true);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Events implements EventFeatureRepository {
  _Events(this.cause);
  final Object cause;
  @override
  Future<bool> isOwner(int clanId) async => throw cause;
  @override
  Future<PageData<EventPlace>> places(int clanId, int page) async =>
      const PageData([], last: true);
  @override
  Future<PageData<EventDetail>> month(
          int clanId, int page, String from, String to,
          {String? type, String? status}) async =>
      const PageData([], last: true);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The owner check can fail because the server refuses it or because nothing
/// came back. Each of these screens has to say which one it was.
void main() {
  final screens = <String, Widget Function(Object)>{
    'campaign': (c) => CampaignScreen(repository: _Donations(c), id: 8),
    'list': (c) => DonationListScreen(repository: _Donations(c)),
    'detail': (c) => DonationOperationsScreen(repository: _Donations(c), id: 5),
    'events': (c) => Provider<EventFeatureRepository>.value(
        value: _Events(c),
        child: const Scaffold(body: EventsScreen(clanId: 7))),
  };
  final causes = <String, (Object, String, String)>{
    '403': (
      const ApiError(AppStrings.forbidden, status: 403),
      AppStrings.forbidden,
      AppStrings.permissionUnknown
    ),
    'offline': (
      const ApiError(AppStrings.networkError),
      AppStrings.permissionUnknown,
      AppStrings.forbidden
    ),
  };
  for (final screen in screens.entries) {
    for (final cause in causes.entries) {
      for (final scale in const [1.0, 2.0]) {
        testWidgets('${screen.key} screen, ${cause.key}, text x$scale',
            (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(360, 780);
          addTearDown(tester.view.reset);
          final (error, shown, hidden) = cause.value;
          await tester.pumpWidget(MaterialApp(
            theme: appTheme(),
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!),
            home: screen.value(error),
          ));
          await tester.pumpAndSettle();
          final target = find.text(shown);
          for (var i = 0; i < 12 && target.evaluate().isEmpty; i++) {
            await tester.drag(
                find
                    .byWidgetPredicate((w) =>
                        w is Scrollable &&
                        w.axisDirection == AxisDirection.down)
                    .first,
                const Offset(0, -300));
            await tester.pumpAndSettle();
          }
          expect(target, findsOneWidget);
          expect(find.text(hidden), findsNothing);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
