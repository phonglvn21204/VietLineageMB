import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/finance/finance_read_controller.dart';
import 'package:vietlineage_mobile/domain/models/finance_read.dart';
import 'package:vietlineage_mobile/domain/models/page_data.dart';
import 'package:vietlineage_mobile/domain/repositories/finance_read_repository.dart';

class FixtureBooks implements FinanceReadRepository {
  @override
  bool get sessionActive => true;

  @override
  Future<PageData<FinanceBookRow>> book(
      int planId, FinanceBookKind kind, int page) async {
    const bank = FinanceBookRow(id: 7, kind: 'BANK_DONATION');
    const cash = FinanceBookRow(id: 7, kind: 'CASH_CONTRIBUTION');
    const next = FinanceBookRow(id: 8, kind: 'CASH_CONTRIBUTION');
    return page == 0
        ? const PageData([bank, cash], last: false)
        : const PageData([cash, next], last: true);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

void main() {
  test('contributions keep bank and cash identities, dedupe shifted pages',
      () async {
    final reader = FinanceReadController(FixtureBooks(), 1, () => true,
        ownCash: false);
    final pages = reader.pages(FinanceBookKind.contributions);
    addTearDown(pages.dispose);
    await pages.start();
    await pages.loadNext();
    expect(pages.items.map((item) => (item.kind, item.id)), [
      ('BANK_DONATION', 7),
      ('CASH_CONTRIBUTION', 7),
      ('CASH_CONTRIBUTION', 8)
    ]);
    expect(pages.last, isTrue);
    await pages.refresh();
    expect(pages.items.length, 2);
    await pages.loadNext();
    expect(pages.items.length, 3);
  });

  test('entries and history dedupe by ID, not kind', () async {
    final reader = FinanceReadController(FixtureBooks(), 1, () => true,
        ownCash: false);
    for (final kind in [FinanceBookKind.entries, FinanceBookKind.history]) {
      final pages = reader.pages(kind);
      addTearDown(pages.dispose);
      await pages.start();
      await pages.loadNext();
      expect(pages.items.map((item) => item.id), [7, 8]);
      expect(pages.last, isTrue);
    }
  });
}
