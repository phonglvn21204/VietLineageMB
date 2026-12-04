import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/presentation/feedback/screens/feedback_screen.dart';
import 'package:vietlineage_mobile/presentation/heritage/screens/photo_library_screen.dart';
import 'package:vietlineage_mobile/presentation/heritage/screens/photo_restoration_screen.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';

void main() {
  setUp(() {
    final views = TestWidgetsFlutterBinding.instance.platformDispatcher.views;
    final view = views.single;
    view.physicalSize = const Size(390, 844);
    view.devicePixelRatio = 1;
    addTearDown(view.resetPhysicalSize);
    addTearDown(view.resetDevicePixelRatio);
  });
  testWidgets('opens an album and views a photo', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PhotoLibraryScreen()));
    await tester.ensureVisible(find.text(AppStrings.familyAlbum));
    await tester.tap(find.text(AppStrings.familyAlbum));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(AppStrings.familyMemory));
    await tester.tap(find.text(AppStrings.familyMemory));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
  });

  testWidgets('selects an image without reporting AI success', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PhotoRestorationScreen()));
    await tester.scrollUntilVisible(
        find.text(AppStrings.chooseSamplePhoto), 100);
    await tester.tap(find.text(AppStrings.chooseSamplePhoto));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.clanTemple));
    await tester.pumpAndSettle();
    expect(
        find.byWidgetPredicate((widget) =>
            widget is Image && widget.semanticLabel == AppStrings.clanTemple),
        findsOneWidget);
    await tester.scrollUntilVisible(
        find.text(AppStrings.changeSamplePhoto), 100);
    expect(find.text(AppStrings.changeSamplePhoto), findsOneWidget);
    await tester.scrollUntilVisible(find.byType(FilledButton), 100);
    final action = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, AppStrings.startRestoration),
    );
    expect(action.onPressed, isNull);
  });

  testWidgets('accepts feedback fields with sending unavailable',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FeedbackScreen()));
    await tester.tap(find.text(AppStrings.feedbackPreview));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.feedbackTechnical).last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Lỗi màn hình');
    expect(find.text('Lỗi màn hình'), findsOneWidget);

    final action = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, AppStrings.sendFeedback),
    );
    expect(action.onPressed, isNull);
  });
}
