import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/domain/models/event_options.dart';
import 'package:vietlineage_mobile/presentation/events/widgets/goong_map_preview.dart';
import 'package:vietlineage_mobile/presentation/events/widgets/place_form.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

void main() {
  testWidgets('place form previews saved and resolved points, then clears pin',
      (tester) async {
    PlaceDraft? saved;
    const original = EventPlace(1, 'Nhà thờ họ',
        clanId: 7,
        visibility: 'MEMBERS_ONLY',
        latitude: 10.5,
        longitude: 106.5);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () => showManagedPlaceForm(context,
                        original: original,
                        suggestions: (_) async =>
                            const [PlaceSuggestion('p', 'Địa điểm mới')],
                        resolve: (_) async => const PlaceDraft(
                            name: 'Địa điểm mới',
                            address: 'Địa chỉ mới',
                            latitude: 21,
                            longitude: 105),
                        save: (draft) async {
                          saved = draft;
                          return original;
                        },
                        active: () => true,
                        error: () => null),
                    child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final preview = find.byType(GoongMapPreview);
    expect(tester.widget<GoongMapPreview>(preview).latitude, 10.5);
    expect(tester.widget<GoongMapPreview>(preview).longitude, 106.5);

    Finder field(String label) => find.byWidgetPredicate(
        (widget) => widget is TextField && widget.decoration?.labelText == label);
    await tester.enterText(field(AppStrings.findPlace), 'Địa điểm');
    await tester.tap(find.byTooltip(AppStrings.search));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Địa điểm mới'));
    await tester.pumpAndSettle();
    expect(tester.widget<GoongMapPreview>(preview).latitude, 21);
    expect(tester.widget<GoongMapPreview>(preview).longitude, 105);
    expect(tester.widget<TextField>(field(AppStrings.address)).controller!.text,
        'Địa chỉ mới');

    final latitude = field(AppStrings.latitude);
    await tester.ensureVisible(latitude);
    await tester.enterText(latitude, '22');
    await tester.pumpAndSettle();
    expect(tester.widget<GoongMapPreview>(preview).latitude, 22);
    await tester.enterText(latitude, '91');
    await tester.pumpAndSettle();
    expect(preview, findsNothing);

    final clear = find.text(AppStrings.locationClearPin);
    await tester.ensureVisible(clear);
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(preview, findsNothing);
    expect(tester.widget<TextField>(latitude).controller!.text, isEmpty);
    expect(
        tester
            .widget<TextField>(field(AppStrings.longitude))
            .controller!
            .text,
        isEmpty);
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
