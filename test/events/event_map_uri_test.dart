import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/domain/models/event_options.dart';
import 'package:vietlineage_mobile/presentation/events/widgets/event_location_card.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

void main() {
  const valid = EventPlace(1, 'Place',
      clanId: 7,
      visibility: 'MEMBERS_ONLY',
      latitude: 10.5,
      longitude: 106.5,
      address: 'Fallback');

  test('search and directions use distinct HTTPS URLs', () {
    final search = eventMapUri(valid, directions: false)!;
    final directions = eventMapUri(valid, directions: true)!;
    expect(search.scheme, 'https');
    expect(search.host, 'www.google.com');
    expect(search.path, '/maps/search/');
    expect(search.queryParameters, {'api': '1', 'query': '10.5,106.5'});
    expect(directions.path, '/maps/dir/');
    expect(
        directions.queryParameters, {'api': '1', 'destination': '10.5,106.5'});
  });

  test('invalid coordinates fall back to trimmed address or no URL', () {
    const invalid = EventPlace(2, 'Place',
        clanId: 7,
        visibility: 'MEMBERS_ONLY',
        latitude: 91,
        longitude: 106,
        address: '  Hà Nội  ');
    expect(
        eventMapUri(invalid, directions: true)?.queryParameters['destination'],
        'Hà Nội');
    const missing = EventPlace(3, 'Place',
        clanId: 7, visibility: 'MEMBERS_ONLY', latitude: double.nan);
    expect(eventMapUri(missing, directions: false), isNull);
    expect(eventMapUri(null, directions: true), isNull);
  });

  testWidgets('map buttons keep explicit consent before external launch',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: EventLocationCard(place: valid))));
    expect(find.text(AppStrings.openMap), findsOneWidget);
    expect(find.text(AppStrings.directions), findsOneWidget);
    await tester.tap(find.text(AppStrings.openMap));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.mapExternal), findsOneWidget);
    expect(
        find.widgetWithText(FilledButton, AppStrings.openMap), findsOneWidget);
    await tester.tap(find.text(AppStrings.cancel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.directions));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, AppStrings.directions),
        findsOneWidget);
    await tester.tap(find.text(AppStrings.cancel));
    await tester.pumpAndSettle();
  });
}
