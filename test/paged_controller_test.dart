import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/common/paged_controller.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';

void main() {
  test('loads pages from zero and stops at last page', () async {
    final pages = <int>[];
    final controller = PagedController<int>((page) async {
      pages.add(page);
      return PageData([page], last: page == 1);
    });
    await controller.start();
    await controller.loadNext();
    await controller.loadNext();
    expect(pages, [0, 1]);
    expect(controller.items, [0, 1]);
    controller.dispose();
  });

  test('refresh ignores an earlier pending result', () async {
    final older = Completer<PageData<int>>();
    final newer = Completer<PageData<int>>();
    var calls = 0;
    final controller = PagedController<int>((_) => calls++ == 0 ? older.future : newer.future);
    final first = controller.start();
    final second = controller.refresh();
    newer.complete(const PageData([2], last: true));
    await second;
    older.complete(const PageData([1], last: true));
    await first;
    expect(controller.items, [2]);
    controller.dispose();
  });
}
