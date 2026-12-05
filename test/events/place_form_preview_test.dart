import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/domain/models/event_options.dart';
import 'package:vietlineage_mobile/presentation/events/widgets/goong_map_preview.dart';
import 'package:vietlineage_mobile/presentation/events/widgets/place_form.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

Finder field(String label) => find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.labelText == label);

void main() {
  testWidgets('place preview follows valid points and clears pin',
      (tester) async {
    PlaceDraft? saved;
    const original = EventPlace(1, 'Nhà thờ họ',
        clanId: 7,
        visibility: 'MEMBERS_ONLY',
        latitude: 10.5,
        longitude: 106.5);

    Future<void> open(BuildContext context) async {
      await showManagedPlaceForm(context,
          original: original,
          suggestions: (_) async => const [PlaceSuggestion('p', 'Kết quả')],
          resolve: (_) async => const PlaceDraft(
              name: 'Tên mới',
              address: 'Địa chỉ mới',
              latitude: 21,
              longitude: 105),
          save: (draft) async {
            saved = draft;
            return original;
          },
          active: () => true,
          error: () => null);
    }

    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () => open(context),
                    child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final preview = find.byType(GoongMapPreview);
    GoongMapPreview current() => tester.widget<GoongMapPreview>(preview);
    String value(String label) =>
        tester.widget<TextField>(field(label)).controller!.text;
    expect(current().latitude, 10.5);
    expect(current().longitude, 106.5);
    await tester.enterText(field(AppStrings.findPlace), 'Địa điểm');
    await tester.tap(find.byTooltip(AppStrings.search));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kết quả'));
    await tester.pumpAndSettle();
    expect(current().latitude, 21);
    expect(current().longitude, 105);
    expect(value(AppStrings.address), 'Địa chỉ mới');

    final latitude = field(AppStrings.latitude);
    await tester.ensureVisible(latitude);
    await tester.enterText(latitude, '22');
    await tester.pumpAndSettle();
    expect(current().latitude, 22);
    await tester.enterText(latitude, '91');
    await tester.pumpAndSettle();
    expect(preview, findsNothing);

    final clear = find.text(AppStrings.locationClearPin);
    await tester.ensureVisible(clear);
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(preview, findsNothing);
    expect(value(AppStrings.latitude), isEmpty);
    expect(value(AppStrings.longitude), isEmpty);
    final save = find.text(AppStrings.saveEvent);
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saved, isNotNull);
    expect(saved!.latitude, isNull);
    expect(saved!.longitude, isNull);
    expect(saved!.address, 'Địa chỉ mới');
  });
}
