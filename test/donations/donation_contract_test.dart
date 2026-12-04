import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/data/mappers/donation_mapper.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/donation.dart';
import 'package:vietlineage_mobile/session_store/financial_intent_store.dart';

class MemoryIntentStore implements FinancialIntentStore {
  final values = <String, String>{};
  @override
  Future<String?> read(String slot) async => values[slot];
  @override
  Future<void> write(String slot, String value) async {
    values[slot] = value;
  }

  @override
  Future<void> clear(String slot) async {
    values.remove(slot);
  }
}

Map<String, dynamic> instruction() => {
      'snapshotId': 1,
      'bankSource': 'TEST',
      'accountNumber': '000123',
      'holderName': 'Fixture',
      'verificationBasis': 'SEPAY_LINKED_ACCOUNT',
      'paymentCode': 'VLABCDEFGHIJKLMNOP',
      'transferContent': 'VLABCDEFGHIJKLMNOP',
      'amount': 120000,
      'qrUrl': 'https://vietqr.app/img/test',
      'expiresAt': '2026-12-05T10:00:00',
    };

void main() {
  test('VND validation is integer and bounded', () {
    expect(DonationInput.parseAmount('1'), 1);
    expect(DonationInput.parseAmount('999999999999'), 999999999999);
    for (final input in ['0', '-1', '1.5', '1e3', '1,000', '1000000000000']) {
      expect(DonationInput.parseAmount(input), isNull);
    }
    expect(DonationInput.validMessage('line\nbreak'), isFalse);
  });

  test('QR allowlist, payment code, and Vietnam expiry', () {
    final value = decodeInstructions(instruction());
    expect(value.accountNumber, '000123');
    expect(value.expiresAt.toUtc(), DateTime.utc(2026, 12, 5, 3));
    expect(value.expiredAt(DateTime.utc(2026, 12, 5, 3)), isTrue);
    for (final url in [
      'http://vietqr.app/img/test',
      'https://vietqr.app.evil.example/img/test',
      'https://evil@vietqr.app/img/test',
      'https://vietqr.app:444/img/test',
      'https://vietqr.app/other',
    ]) {
      expect(() => decodeInstructions({...instruction(), 'qrUrl': url}),
          throwsA(isA<AppFailure>()));
    }
    expect(
        () =>
            decodeInstructions({...instruction(), 'transferContent': 'wrong'}),
        throwsA(isA<AppFailure>()));
  });

  test('timeout keeps key/body across guard recreation; different body blocked',
      () async {
    final store = MemoryIntentStore();
    final keys = <String>[];
    final body = {'amount': 500, 'expectedCampaignVersion': 2};
    Future<int> attempt(FinancialIntentGuard guard, Map<String, dynamic> data,
            {bool timeout = false}) =>
        guard.send(
          slot: 'create.1.2.3',
          body: data,
          requireSession: () {},
          definitelyRejected: (_) => false,
          request: (key) async {
            keys.add(key);
            if (timeout) throw TimeoutException('fixture');
            return 7;
          },
        );
    await expectLater(attempt(FinancialIntentGuard(store), body, timeout: true),
        throwsA(isA<TimeoutException>()));
    expect(store.values.values.single, isNot(contains('amount')));
    await expectLater(
        attempt(FinancialIntentGuard(store), {...body, 'amount': 600}),
        throwsA(isA<FinancialIntentBlocked>()));
    expect(await attempt(FinancialIntentGuard(store), body), 7);
    expect(keys.length, 2);
    expect(keys[0], keys[1]);
    expect(store.values, isEmpty);
    await attempt(FinancialIntentGuard(store), body);
    expect(keys.last, isNot(keys.first));
  });

  test('concurrent submit is blocked and changed session cannot send',
      () async {
    final guard = FinancialIntentGuard(MemoryIntentStore());
    final gate = Completer<int>();
    var calls = 0;
    Future<int> send() => guard.send(
          slot: 'test',
          body: {'amount': 100},
          requireSession: () {},
          definitelyRejected: (_) => false,
          request: (_) {
            calls++;
            return gate.future;
          },
        );
    final first = send();
    await expectLater(send(), throwsA(isA<FinancialIntentBlocked>()));
    gate.complete(1);
    expect(await first, 1);
    expect(calls, 1);
    await expectLater(
        guard.send(
          slot: 'expired',
          body: {'amount': 100},
          requireSession: () {
            throw StateError('session');
          },
          definitelyRejected: (_) => false,
          request: (_) async {
            calls++;
            return 1;
          },
        ),
        throwsStateError);
    expect(calls, 1);
  });
}
