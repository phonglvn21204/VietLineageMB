import 'package:crypto/crypto.dart';
import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../api_client/api_error.dart';
import '../../domain/failure.dart';
import '../../domain/models/event_finance.dart';
import '../../domain/models/finance_read.dart';
import '../../domain/repositories/finance_read_repository.dart';
import '../../domain/models/finance_management.dart';
import '../../domain/models/page_data.dart';
import '../../domain/models/private_photo.dart';
import '../../domain/repositories/finance_management_repository.dart';
import '../../session_store/financial_intent_store.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/event_finance_mapper.dart';
import '../mappers/json_reader.dart';
import '../mappers/private_photo_mapper.dart';
import 'rest_event_finance_repository.dart';

class RestFinanceManagementRepository
    implements FinanceManagementRepository, FinanceReadRepository {
  RestFinanceManagementRepository(
      this.api, this.guard, this.clanId, this.eventId, this.userId)
      : _epoch = api.sessionEpoch;
  final ApiClient api;
  final FinancialIntentGuard guard;
  final int clanId, eventId, userId, _epoch;
  final _proofIntents = <String, _FinanceProofIntent>{};
  String get _base => ApiEndpoints.finance(clanId, eventId);
  @override
  bool get sessionActive => api.sessionEpoch == _epoch;
  void _require() => api.requireSessionEpoch(_epoch);
  @override
  Future<FinancePlan> plan() async {
    _require();
    return RestEventFinanceRepository(api, clanId, eventId, userId).plan();
  }

  @override
  Future<PageData<FinanceCashReceipt>> cash(int planId, int page) async {
    _require();
    final raw =
        await api.get('$_base/cash-contributions', query: pageQuery(page));
    _require();
    return decodePage(raw, (j) {
      final value = decodeFinanceCash(j);
      if (value.planId != planId) {
        throw const AppFailure(AppStrings.scopeMismatch);
      }
      return value;
    });
  }

  @override
  Future<PageData<FinanceExpense>> expenses(int planId, int page) async {
    _require();
    return RestEventFinanceRepository(api, clanId, eventId, userId)
        .expenses(planId, page);
  }

  bool _rejected(Object error) =>
      error is ApiError &&
      (const {400, 403, 404, 415, 422}.contains(error.status) ||
          const {
            'EVENT_FINANCE_VERSION_CONFLICT',
            'EVENT_FINANCE_STATE_CONFLICT',
            'EVENT_FINANCE_INSUFFICIENT_FUNDS'
          }.contains(error.code));

  @override
  Future<void> execute(FinanceCommand command) async {
    _require();
    try {
      await guard.send<void>(
          slot: 'finance.$userId.$clanId.$eventId',
          body: {
            'path': command.path,
            'method': command.method,
            'body': command.body
          },
          requireSession: _require,
          request: (key) async {
            final raw = switch (command.method) {
              'PUT' => await api.put('$_base${command.path}', command.body,
                  idempotencyKey: key),
              'PATCH' => await api.patch('$_base${command.path}', command.body,
                  idempotencyKey: key),
              _ => await api.post('$_base${command.path}', command.body,
                  idempotencyKey: key),
            };
            _require();
            final j = jsonObject(raw);
            final id = positiveId(j, 'resourceId');
            if (j['resourceType'] != command.resourceType ||
                (command.id != null && id != command.id) ||
                requiredField<int>(j, 'resultVersion') < 0 ||
                requiredField<String>(j, 'state').isEmpty) {
              throw const AppFailure(AppStrings.invalidResponse);
            }
          },
          definitelyRejected: _rejected);
    } on ApiError catch (e) {
      if (_rejected(e)) {
        final settling = command.body['action'] == 'CLOSE' ||
            command.body['action'] == 'SETTLE';
        throw FinanceCommandRejected(
            settling && e.code == 'EVENT_FINANCE_STATE_CONFLICT'
                ? AppStrings.financeSettlementRejected
                : e.message);
      }
      rethrow;
    }
  }

  @override
  Future<int> proof(
      int planId, int id, int version, String purpose, PrivatePhoto photo,
      {bool restart = false}) async {
    _require();
    final slot = '$planId:$id:$version:$purpose';
    final fingerprint = sha256.convert(photo.bytes).toString();
    final previous = _proofIntents[slot];
    if (previous?.busy == true) {
      throw const AppFailure(AppStrings.proofUncertain);
    }
    if (previous != null && previous.canRestart) {
      if (!restart) {
        throw const FinanceProofRestartRequired(
            AppStrings.financeProofRestartRequired);
      }
      _proofIntents.remove(slot);
    } else if (restart) {
      // A restart is never allowed for unknown reserve/finalize or READY.
      throw const AppFailure(AppStrings.proofUncertain);
    }
    final intent =
        _proofIntents.putIfAbsent(slot, () => _FinanceProofIntent(fingerprint));
    if (intent.fingerprint != fingerprint || intent.busy) {
      throw const AppFailure(AppStrings.proofUncertain);
    }
    if (intent.readyId != null) return intent.readyId!;
    final cash = purpose.startsWith('CASH_');
    void validate(Map<String, dynamic> value, int ticketId) {
      if (value['planId'] != planId ||
          value['purpose'] != purpose ||
          value[cash ? 'cashContributionId' : 'expenseId'] != id ||
          value['mime'] != photo.mime ||
          value['sizeBytes'] != photo.bytes.length ||
          positiveId(value, 'id') != ticketId) {
        throw const AppFailure(AppStrings.scopeMismatch);
      }
    }

    intent.busy = true;
    try {
      if (intent.ticketId == null) {
        if (intent.reserveAttempted) {
          throw const AppFailure(AppStrings.proofUncertain);
        }
        intent.reserveAttempted = true;
        try {
          final raw = jsonObject(await api.post('$_base/proof-uploads', {
            'expectedVersion': version,
            'purpose': purpose,
            cash ? 'cashContributionId' : 'expenseId': id,
            'mime': photo.mime,
            'sizeBytes': photo.bytes.length
          }));
          _require();
          final ticket = jsonObject(raw['proof']);
          final ticketId = positiveId(ticket, 'id');
          validate(ticket, ticketId);
          intent.ticketId = ticketId;
          final expiry = requiredField<String>(ticket, 'expiresAt');
          final expiresAt = DateTime.tryParse(expiry);
          if (expiresAt == null ||
              !RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(expiry)) {
            throw const AppFailure(AppStrings.invalidResponse);
          }
          intent.expiresAt = expiresAt;
          intent.upload = decodeSignedPrivateFile(
              jsonObject(raw['upload']), 'PUT',
              mime: photo.mime);
        } catch (cause) {
          if (_rejected(cause) && intent.ticketId == null) {
            _proofIntents.remove(slot);
          }
          rethrow;
        }
      }
      if (intent.canRestart) {
        throw const FinanceProofRestartRequired(
            AppStrings.financeProofRestartRequired);
      }
      if (!intent.uploaded) {
        final upload = intent.upload;
        if (upload == null || !upload.fresh) {
          throw const AppFailure(AppStrings.proofUncertain);
        }
        await api.putSignedPhoto(upload.url, photo.bytes, upload.headers);
        _require();
        intent.uploaded = true;
      }
      if (intent.canRestart) {
        throw const FinanceProofRestartRequired(
            AppStrings.financeProofRestartRequired);
      }
      final ticketId = intent.ticketId!;
      // Once finalize is attempted, even expiry cannot establish non-READY.
      intent.finalizeAttempted = true;
      final Map<String, dynamic> result;
      try {
        result = jsonObject(await api.post(
            '$_base/proof-uploads/$ticketId/finalize',
            {'expectedVersion': version}));
      } on ApiError catch (cause) {
        if (cause.status == 409 && cause.code == 'FINANCIAL_PROOF_MISMATCH') {
          _require();
          intent.failed = true;
          intent.upload = null;
          throw const FinanceProofRestartRequired(
              AppStrings.financeProofRestartRequired);
        }
        rethrow;
      }
      _require();
      validate(result, ticketId);
      if (result['state'] == 'FAILED') {
        intent.failed = true;
        intent.upload = null;
        throw const FinanceProofRestartRequired(
            AppStrings.financeProofRestartRequired);
      }
      if (result['state'] != 'READY') {
        throw const AppFailure(AppStrings.invalidResponse);
      }
      intent.readyId = ticketId;
      intent.upload = null;
      return ticketId;
    } finally {
      intent.busy = false;
    }
  }

  RestEventFinanceRepository _reader() {
    _require();
    return RestEventFinanceRepository(api, clanId, eventId, userId);
  }

  @override
  Future<FinanceReport> report(int planId) => _reader().report(planId);

  @override
  Future<FinanceRecordDetail> record(int planId, int id,
          {required bool cash, required bool ownCash}) =>
      _reader().record(planId, id, cash: cash, ownCash: ownCash);

  @override
  Future<SignedPrivateFile> downloadFinanceProof(int proofId) =>
      _reader().downloadFinanceProof(proofId);

  @override
  Future<PageData<FinanceBookRow>> book(
          int planId, FinanceBookKind kind, int page) =>
      _reader().book(planId, kind, page);
}

class _FinanceProofIntent {
  _FinanceProofIntent(this.fingerprint);
  final String fingerprint;
  bool busy = false, reserveAttempted = false, uploaded = false;
  bool failed = false, finalizeAttempted = false;
  int? ticketId, readyId;
  DateTime? expiresAt;
  SignedPrivateFile? upload;

  bool get canRestart =>
      readyId == null &&
      (failed ||
          (ticketId != null &&
              !finalizeAttempted &&
              expiresAt != null &&
              !DateTime.now().isBefore(expiresAt!)));
}
