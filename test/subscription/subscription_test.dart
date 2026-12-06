import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/application/subscription/subscription_controller.dart';
import 'package:vietlineage_mobile/data/repositories/rest_subscription_repository.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/subscription.dart';
import 'package:vietlineage_mobile/presentation/subscription/screens/subscription_screen.dart';
import 'package:vietlineage_mobile/session_store/financial_intent_store.dart';
import 'package:vietlineage_mobile/shared_ui/constants/subscription_strings.dart';
import '../donations/donation_contract_test.dart' show MemoryIntentStore;
import '../support/stub_api.dart';

const _current = {
  'clanId': 7,
  'planCode': 'FREE',
  'maxTrees': 1,
  'maxMembers': 100
};
const _plan = {
  'id': 9,
  'code': 'FAMILY',
  'name': 'Gia đình',
  'price': 49000,
  'currency': 'VND',
  'durationDays': 30,
  'maxTrees': 5,
  'maxMembers': 2000,
  'maxRetroRestorations': 5,
  'version': 2
};
const _usage = {
  'subscription': _current,
  'treeCount': 1,
  'memberCount': 16,
  'treesExceeded': false,
  'membersExceeded': false,
  'retro': {'limit': 3, 'consumed': 2, 'reserved': 0, 'remaining': 1}
};
const _order = {
  'id': 10,
  'clanId': 7,
  'orderCode': 'TEST001',
  'planCode': 'FAMILY',
  'amount': 49000,
  'currency': 'VND',
  'state': 'PENDING',
  'version': 1,
  'paymentExpiresAt': '2090-01-01T00:00:00Z',
  'paymentProvider': 'SEPAY',
  'transfer': {
    'environment': 'SANDBOX',
    'bankCode': 'TEST',
    'accountNumber': '0000123456',
    'holderName': 'Fixture',
    'amount': 49000,
    'transferContent': 'TEST001',
    'qrUrl': 'https://vietqr.app/img/test'
  }
};

void main() {
  test(
      'member can read catalog and current plan but cannot create or list owner orders',
      () async {
    final requests = <RequestOptions>[];
    final api = await stubApi(
        requests,
        (r) => switch (r.path) {
              '/clans/7/subscription' => const StubReply(200, data: _current),
              '/subscriptions' => const StubReply(200, data: [_plan]),
              '/clans/7/subscription/usage' => const StubReply(403),
              _ => const StubReply(500),
            });
    final repo = RestSubscriptionRepository(
        api, FinancialIntentGuard(MemoryIntentStore()), 7, 5);
    final c = SubscriptionController(repo);
    addTearDown(c.dispose);
    await c.load();
    expect(c.error, isNull);
    expect(c.owner, isFalse);
    expect(c.current?.free, isTrue);
    expect(c.plans.single.price, 49000);
    expect(c.blocked(c.plans.single), SubscriptionStrings.ownerOnly);
    await expectLater(repo.create(c.plans.single), throwsA(isA<AppFailure>()));
    expect(
        requests.where((r) =>
            r.method == 'POST' || r.path.contains('subscription-orders')),
        isEmpty);
  });

  test(
      'create uses exact plan version and persistent idempotency key; pending blocks another order',
      () async {
    final requests = <RequestOptions>[];
    var posted = false;
    final api = await stubApi(
        requests,
        (r) => switch (r.path) {
              '/clans/7/subscription' => const StubReply(200, data: _current),
              '/subscriptions' => const StubReply(200, data: [_plan]),
              '/clans/7/subscription/usage' =>
                const StubReply(200, data: _usage),
              '/clans/7/subscription-orders' => r.method == 'POST'
                  ? (() {
                      posted = true;
                      return const StubReply(201, data: _order);
                    })()
                  : StubReply(200, data: {
                      'content': [if (posted) _order],
                      'last': true
                    }),
              _ => const StubReply(404),
            });
    final c = SubscriptionController(RestSubscriptionRepository(
        api, FinancialIntentGuard(MemoryIntentStore()), 7, 5));
    addTearDown(c.dispose);
    await c.load();
    expect(c.usage?.retroConsumed, 2);
    final result = await c.buy(c.plans.single);
    expect(result?.state, 'PENDING');
    expect(c.current?.free, isTrue);
    expect(result?.transfer?.account, '0000123456');
    final post = requests.singleWhere((r) => r.method == 'POST');
    expect(post.data, {'planCode': 'FAMILY', 'planVersion': 2});
    expect(
        post.headers.entries.any((e) =>
            e.key.toLowerCase() == 'idempotency-key' &&
            RegExp(r'^[a-f0-9]{48}$').hasMatch(e.value.toString())),
        isTrue);
    expect(await c.buy(c.plans.single), isNull);
    expect(requests.where((r) => r.method == 'POST'), hasLength(1));
  });

  test('reject foreign clan and unsafe payment URLs', () async {
    final api = await stubApi(
        <RequestOptions>[],
        (_) => StubReply(200,
            data: Map<String, Object?>.of(_current)..['clanId'] = 8));
    final repo = RestSubscriptionRepository(
        api, FinancialIntentGuard(MemoryIntentStore()), 7, 5);
    await expectLater(repo.current(), throwsA(isA<AppFailure>()));
    expect(subscriptionCheckoutUri('https://sandbox.vnpayment.vn/pay?test=1'),
        isNotNull);
    for (final bad in [
      'http://sandbox.vnpayment.vn/pay',
      'https://sandbox.vnpayment.vn.evil.test/pay',
      'https://evil@sandbox.vnpayment.vn/pay'
    ]) {
      expect(subscriptionCheckoutUri(bad), isNull);
    }
    expect(subscriptionQrUri('https://vietqr.app.evil.test/img/test'), isNull);
    expect(subscriptionRatio(120, 100), 1);
    expect(subscriptionRatio(0, 0), 0);
  });

  test(
      'owner can cancel pending order using version and period using period ID',
      () async {
    final requests = <RequestOptions>[];
    final api = await stubApi(
        requests,
        (r) => switch (r.path) {
              '/clans/7/subscription/usage' =>
                const StubReply(200, data: _usage),
              '/clans/7/subscription-orders/10' =>
                const StubReply(200, data: _order),
              '/clans/7/subscription-orders/10/cancel' => StubReply(
                  200,
                  data: Map<String, Object?>.of(_order)
                    ..['state'] = 'CANCELLED'
                    ..['version'] = 2,
                ),
              '/clans/7/subscription/cancel' => StubReply(
                  200,
                  data: Map<String, Object?>.of(_current)
                    ..['planCode'] = 'FAMILY'
                    ..['lastPeriodId'] = 3
                    ..['cancellationRequestedAt'] = '2026-12-07T00:00:00Z',
                ),
              _ => const StubReply(404),
            });
    final repo = RestSubscriptionRepository(
        api, FinancialIntentGuard(MemoryIntentStore()), 7, 5);
    await repo.cancelOrder(await repo.order(10));
    await repo.cancelPeriod(const ClanSubscription(
        clanId: 7,
        planCode: 'FAMILY',
        maxTrees: 5,
        maxMembers: 2000,
        periodId: 3));
    final posts = requests.where((r) => r.method == 'POST').toList();
    expect(posts[0].data, {'version': 1});
    expect(posts[1].data, {'periodId': 3});
  });

  testWidgets(
      'screen shows live catalog and usage without hardcoded demo amounts',
      (tester) async {
    final api = await stubApi(
        <RequestOptions>[],
        (r) => switch (r.path) {
              '/clans/7/subscription' => const StubReply(200, data: _current),
              '/subscriptions' => const StubReply(200, data: [_plan]),
              '/clans/7/subscription/usage' =>
                const StubReply(200, data: _usage),
              '/clans/7/subscription-orders' =>
                const StubReply(200, data: {'content': [], 'last': true}),
              _ => const StubReply(404),
            });
    await tester.pumpWidget(MaterialApp(
        home: SubscriptionScreen(
            repository: RestSubscriptionRepository(
                api, FinancialIntentGuard(MemoryIntentStore()), 7, 5))));
    await tester.pumpAndSettle();
    expect(find.text(SubscriptionStrings.title), findsOneWidget);
    expect(find.text('Gói miễn phí'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('49.000 đ'), 250);
    expect(find.text('49.000 đ'), findsOneWidget);
    await tester.scrollUntilVisible(
        find.text(SubscriptionStrings.noOrders), 250);
    expect(find.text(SubscriptionStrings.noOrders), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
