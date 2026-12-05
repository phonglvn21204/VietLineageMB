import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/common/paged_controller.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/shared_ui/constants/app_strings.dart';
import 'package:vietlineage_mobile/shared_ui/widgets/paged_list.dart';

void main() {
  testWidgets('adaptive album grid keeps load-more and large text layout',
      (tester) async {
    final pages = <int>[];
    final controller = PagedController<String>((page) async {
      pages.add(page);
      return page == 0
          ? const PageData(['Album A', 'Album B'], last: false)
          : const PageData(['Album C'], last: true);
    });
    addTearDown(controller.dispose);
    await controller.start();

    Future<void> render(double scale) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 400,
                  height: 500,
                  child: PagedList<String>(
                    controller: controller,
                    adaptiveGrid: true,
                    emptyText: AppStrings.noAlbums,
                    itemBuilder: (_, item) => Card(child: Text(item)),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    await render(1);
    expect(
      tester.getTopLeft(find.text('Album A')).dy,
      tester.getTopLeft(find.text('Album B')).dy,
    );
    await tester.ensureVisible(find.text(AppStrings.loadMore));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.loadMore));
    await tester.pumpAndSettle();
    expect(pages, [0, 1]);
    expect(find.text('Album C'), findsOneWidget);
    expect(find.text(AppStrings.loadMore), findsNothing);

    await render(2);
    expect(
      tester.getTopLeft(find.text('Album B')).dy,
      greaterThan(tester.getTopLeft(find.text('Album A')).dy),
    );
    expect(tester.takeException(), isNull);
  });
}
