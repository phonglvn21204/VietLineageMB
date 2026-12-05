import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/api_client/api_client.dart';
import 'package:vietlineage_mobile/api_client/api_config.dart';
import 'package:vietlineage_mobile/api_client/api_error.dart';
import 'package:vietlineage_mobile/data/repositories/rest_finance_management_repository.dart';
import 'package:vietlineage_mobile/domain/failure.dart';
import 'package:vietlineage_mobile/domain/models/private_photo.dart';
import 'package:vietlineage_mobile/session_store/financial_intent_store.dart';
import '../api_client_test.dart' show MemoryStore;
import '../donations/donation_contract_test.dart' show MemoryIntentStore;

class ProofApi extends ApiClient {
  ProofApi() : super(MemoryStore());
  int reserves = 0, puts = 0;
  final finalized = <int>[];
  String? finalizeError;
  bool reserveTimeout = false, expired = false, verifying = false;
  Map<String, dynamic>? ticket;

  @override
  Future<dynamic> post(String path, Map<String, dynamic> body,
      {String? idempotencyKey}) async {
    if (path.endsWith('/proof-uploads')) {
      reserves++;
      if (reserveTimeout) throw const ApiError('timeout');
      final expiry = DateTime.now()
          .toUtc()
          .add(Duration(minutes: expired ? -1 : 5))
          .toIso8601String();
      ticket = {
        'id': 100 + reserves,
        'planId': 7,
        'purpose': body['purpose'],
        'expenseId': body['expenseId'],
        'mime': body['mime'],
        'sizeBytes': body['sizeBytes'],
        'state': 'PENDING',
        'expiresAt': expiry,
      };
      return {
        'proof': ticket,
        'upload': {
          'url': '${Uri.parse(ApiConfig.baseUrl).origin}/proof-fixture',
          'httpMethod': 'PUT',
          'expiresAt': DateTime.now()
              .toUtc()
              .add(const Duration(minutes: 5))
              .toIso8601String(),
          'requiredHeaders': {'content-type': body['mime']}
        }
      };
    }
    final id = int.parse(path.split('/').reversed.elementAt(1));
    finalized.add(id);
    if (finalizeError == 'timeout') throw const ApiError('timeout');
    if (finalizeError != null) {
      throw ApiError('conflict', status: 409, code: finalizeError);
    }
    return {...ticket!, 'state': verifying ? 'VERIFYING' : 'READY'};
  }

  @override
  Future<void> putSignedPhoto(
      Uri uri, Uint8List bytes, Map<String, String> headers) async {
    puts++;
  }
}

PrivatePhoto file(String suffix) =>
    PrivatePhoto.parse(Uint8List.fromList('%PDF-1.7$suffix'.codeUnits),
        maxBytes: 5242880, allowPdf: true)!;

RestFinanceManagementRepository repository(ProofApi api) =>
    RestFinanceManagementRepository(
        api, FinancialIntentGuard(MemoryIntentStore()), 2, 3, 5);

void main() {
  test('known mismatch needs explicit restart and accepts replacement file',
      () async {
    final api = ProofApi()..finalizeError = 'FINANCIAL_PROOF_MISMATCH';
    final repo = repository(api);
    final first = file('first');
    final second = file('second');
    final recoverable = throwsA(isA<FinanceProofRestartRequired>());
    await expectLater(
        repo.proof(7, 8, 4, 'EXPENSE_PAYMENT', first), recoverable);
    await expectLater(
        repo.proof(7, 8, 4, 'EXPENSE_PAYMENT', first), recoverable);
    expect(api.reserves, 1);
    expect(api.finalized, [101]);
    api.finalizeError = null;
    expect(await repo.proof(7, 8, 4, 'EXPENSE_PAYMENT', second, restart: true),
        102);
    expect(api.reserves, 2);
    expect(api.puts, 2);
    expect(api.finalized, [101, 102]);
    await expectLater(
        repo.proof(7, 8, 4, 'EXPENSE_PAYMENT', first, restart: true),
        throwsA(isA<AppFailure>()));
    expect(api.reserves, 2);
  });

  test('known expiry before finalize permits only explicit restart', () async {
    final api = ProofApi()..expired = true;
    final repo = repository(api);
    await expectLater(repo.proof(7, 8, 4, 'EXPENSE_PAYMENT', file('old')),
        throwsA(isA<FinanceProofRestartRequired>()));
    expect(api.finalized, isEmpty);
    expect(api.puts, 0);
    api.expired = false;
    expect(
        await repo.proof(7, 8, 4, 'EXPENSE_PAYMENT', file('new'),
            restart: true),
        102);
    expect(api.finalized, [102]);
  });

  test('ambiguous finalize and VERIFYING keep same ticket', () async {
    final api = ProofApi()..finalizeError = 'timeout';
    final repo = repository(api);
    final first = file('first');
    final second = file('second');
    await expectLater(
        repo.proof(7, 8, 4, 'EXPENSE_PAYMENT', first), throwsException);
    api.finalizeError = 'EVENT_FINANCE_STATE_CONFLICT';
    await expectLater(
        repo.proof(7, 8, 4, 'EXPENSE_PAYMENT', first), throwsException);
    await expectLater(
        repo.proof(7, 8, 4, 'EXPENSE_PAYMENT', second, restart: true),
        throwsA(isA<AppFailure>()));
    api.finalizeError = null;
    api.verifying = true;
    await expectLater(
        repo.proof(7, 8, 4, 'EXPENSE_PAYMENT', first), throwsException);
    await expectLater(
        repo.proof(7, 8, 4, 'EXPENSE_PAYMENT', second, restart: true),
        throwsA(isA<AppFailure>()));
    api.verifying = false;
    expect(await repo.proof(7, 8, 4, 'EXPENSE_PAYMENT', first), 101);
    expect(api.reserves, 1);
    expect(api.puts, 1);
    expect(api.finalized, [101, 101, 101, 101]);
  });

  test('unknown reserve never creates another ticket', () async {
    final api = ProofApi()..reserveTimeout = true;
    final repo = repository(api);
    final first = file('first');
    await expectLater(
        repo.proof(7, 8, 4, 'EXPENSE_PAYMENT', first), throwsException);
    api.reserveTimeout = false;
    await expectLater(
        repo.proof(7, 8, 4, 'EXPENSE_PAYMENT', first), throwsException);
    await expectLater(
        repo.proof(7, 8, 4, 'EXPENSE_PAYMENT', file('new'), restart: true),
        throwsException);
    expect(api.reserves, 1);
    expect(api.puts, 0);
    expect(api.finalized, isEmpty);
  });
}
