import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../api_client/api_error.dart';
import '../../domain/failure.dart';
import '../../domain/models/donation.dart';
import '../../domain/models/refund_receipt.dart';
import '../../domain/repositories/refund_receipt_repository.dart';
import '../mappers/refund_receipt_mapper.dart';
import '../../domain/models/donation_operation.dart';
import '../../domain/models/donation_proof.dart';
import '../../domain/models/private_photo.dart';
import '../../domain/models/bank_transaction.dart';
import '../../domain/models/donation_configuration.dart';
import '../../domain/models/page_data.dart';
import '../../domain/repositories/donation_repository.dart';
import '../../session_store/financial_intent_store.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/donation_mapper.dart';
import '../mappers/donation_sandbox_mapper.dart';
import '../../domain/models/donation_sandbox.dart';
import '../../domain/repositories/donation_sandbox_repository.dart';
import 'rest_event_finance_repository.dart';
import '../mappers/private_photo_mapper.dart';
import '../mappers/json_reader.dart';

class RestDonationRepository
    implements
        DonationRepository,
        DonationSandboxRepository,
        RefundReceiptRepository {
  RestDonationRepository(this.api, this.guard, this.clanId, this.userId)
      : _epoch = api.sessionEpoch;
  final ApiClient api;
  final FinancialIntentGuard guard;
  @override
  final int clanId, userId;
  final int _epoch;

  @override
  bool get sessionActive => api.sessionEpoch == _epoch;
  void _require() => api.requireSessionEpoch(_epoch);

  Future<dynamic> _get(String path, {Map<String, dynamic>? query}) async {
    _require();
    final result = await api.get(path, query: query);
    _require();
    return result;
  }

  DonationCampaign _campaign(Map<String, dynamic> json, [int? id]) {
    final c = decodeCampaign(json);
    if (c.clanId != clanId || (id != null && c.id != id)) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return c;
  }

  Donation _donation(Map<String, dynamic> json, {int? id, int? campaignId}) {
    final d = decodeDonation(json);
    if (d.clanId != clanId ||
        (id != null && d.id != id) ||
        (campaignId != null && d.campaignId != campaignId) ||
        (d.donorId != null && d.donorId != userId)) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return d;
  }

  @override
  Future<bool> isOwner() async {
    try {
      await _get(ApiEndpoints.bankHub(clanId));
      return true;
    } on ApiError catch (e) {
      if (e.status == 403 || e.status == 404) return false;
      rethrow;
    }
  }

  @override
  Future<PageData<DonationCampaign>> campaigns(int page) async => decodePage(
      await _get(ApiEndpoints.donationCampaigns(clanId),
          query: pageQuery(page)),
      _campaign);

  @override
  Future<DonationCampaign> campaign(int id) async => _campaign(
      jsonObject(await _get(ApiEndpoints.donationCampaign(clanId, id))), id);

  @override
  Future<DonationSummary> summary(int id) async => decodeDonationSummary(
      jsonObject(await _get(ApiEndpoints.donationSummary(clanId, id))));

  @override
  Future<DonationCampaign> command(
      DonationCampaign current, CampaignAction action,
      {String? reason}) async {
    if (current.clanId != clanId || !action.allows(current.status)) {
      throw const AppFailure(AppStrings.conflict);
    }
    final text = reason?.trim();
    if (action == CampaignAction.cancel &&
        (text == null ||
            text.isEmpty ||
            text.length > 2000 ||
            RegExp(r'[\x00-\x1f\x7f-\x9f]').hasMatch(text))) {
      throw const AppFailure(AppStrings.campaignCancelReasonInvalid);
    }
    if (!await isOwner()) throw const AppFailure(AppStrings.forbidden);
    _require();
    final raw = await api
        .post(ApiEndpoints.campaignCommand(clanId, current.id, action.name), {
      'expectedVersion': current.version,
      if (action == CampaignAction.cancel) 'reason': text,
    });
    _require();
    final result = _campaign(jsonObject(raw), current.id);
    if (result.status != action.target || result.version < current.version) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    return result;
  }

  @override
  Future<Donation> create(int campaignId, DonationInput input) async {
    if (input.amount < 1 ||
        input.amount > DonationInput.maxAmount ||
        input.campaignVersion < 0 ||
        input.fundVersion < 0 ||
        !DonationInput.validMessage(input.message ?? '')) {
      throw const AppFailure(AppStrings.badRequest);
    }
    final body = <String, dynamic>{
      'amount': input.amount,
      'currency': 'VND',
      if (input.message?.trim().isNotEmpty ?? false)
        'message': input.message!.trim(),
      'expectedCampaignVersion': input.campaignVersion,
      'expectedFundAccountVersion': input.fundVersion,
    };
    try {
      return await guard.send(
        slot: 'create.$userId.$clanId.$campaignId',
        body: body,
        requireSession: _require,
        request: (key) async {
          final raw = await api.post(
              ApiEndpoints.createDonation(clanId, campaignId), body,
              idempotencyKey: key);
          _require();
          return _donation(jsonObject(jsonObject(raw)['donation']),
              campaignId: campaignId);
        },
        definitelyRejected: (e) =>
            e is ApiError &&
            ([400, 403, 404, 415, 422].contains(e.status) ||
                e.code == 'DONATION_VERSION_CONFLICT'),
      );
    } on FinancialIntentBlocked {
      throw const DonationWriteFailure(DonationWriteProblem.unresolved);
    } on ApiError catch (e) {
      if (e.code == 'DONATION_VERSION_CONFLICT') {
        throw const DonationWriteFailure(DonationWriteProblem.staleVersion);
      }
      if ([400, 403, 404, 415, 422].contains(e.status)) {
        throw DonationWriteFailure(DonationWriteProblem.rejected,
            message: e.message);
      }
      rethrow;
    }
  }

  @override
  Future<PageData<Donation>> mine(int page) async {
    final result = decodePage(
        await _get(ApiEndpoints.myDonations, query: pageQuery(page)),
        decodeDonation);
    // The endpoint is account-wide; filter only the active clan, preserving pagination.
    if (result.items.any((d) => d.donorId != null && d.donorId != userId)) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return PageData(
      result.items.where((d) => d.clanId == clanId).toList(growable: false),
      last: result.last,
    );
  }

  @override
  Future<PageData<Donation>> ledger(int page) async => decodePage(
          await _get(ApiEndpoints.donationLedger(clanId),
              query: pageQuery(page)), (json) {
        final item = decodeDonation(json);
        if (item.clanId != clanId) {
          throw const AppFailure(AppStrings.scopeMismatch);
        }
        return item;
      });

  BankTransaction _bankTransaction(Map<String, dynamic> j) {
    final amount = requiredField<int>(j, 'amount');
    final version = requiredField<int>(j, 'version');
    final direction = requiredField<String>(j, 'direction');
    if (amount < 0 || version < 0 || !{'credit', 'debit'}.contains(direction)) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    return BankTransaction(
        id: positiveId(j, 'id'),
        version: version,
        status: requiredField<String>(j, 'status'),
        transactionId: requiredField<String>(j, 'transactionId'),
        direction: direction,
        amount: amount,
        reason: optionalText(j, 'reason'),
        content: optionalText(j, 'content'),
        occurredAt: optionalText(j, 'bankOccurredAt'),
        donationId:
            j['donationId'] == null ? null : positiveId(j, 'donationId'),
        reviewReason: optionalText(j, 'reviewReason'));
  }

  @override
  Future<PageData<BankTransaction>> bankTransactions(int page) async =>
      decodePage(
          await _get(ApiEndpoints.donationBankTransactions(clanId),
              query: pageQuery(page)),
          _bankTransaction);

  @override
  Future<BankTransaction> reviewBank(BankTransaction transaction, String reason,
      {int? donationId}) async {
    if (!transaction.canReview ||
        !validConfigText(reason.trim(), 2000, required: true) ||
        (donationId != null && !transaction.canMatch)) {
      throw const AppFailure(AppStrings.badRequest);
    }
    if (!await isOwner()) throw const AppFailure(AppStrings.forbidden);
    if (donationId != null) {
      final item = await detail(donationId);
      if (!item.pending) throw const AppFailure(AppStrings.conflict);
    }
    _require();
    final result = _bankTransaction(jsonObject(await api
        .post(ApiEndpoints.donationBankReview(clanId, transaction.id), {
      'expectedVersion': transaction.version,
      'decision': donationId == null ? 'IGNORE' : 'MATCH',
      'reason': reason.trim(),
      if (donationId != null) 'donationId': donationId,
    })));
    _require();
    if (result.id != transaction.id || result.version < transaction.version) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return result;
  }

  @override
  Future<Donation> detail(int id) async {
    final item =
        decodeDonation(jsonObject(await _get(ApiEndpoints.donation(id))));
    if (item.clanId != clanId || item.id != id) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    // Backend allows donor or current owner. Recheck owner before exposing
    // someone else's record; own-only create/mine validation is unchanged.
    if (item.donorId != null && item.donorId != userId && !await isOwner()) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return item;
  }

  RefundRequest _refund(Map<String, dynamic> j) {
    int number(String key) {
      final value = requiredField<int>(j, key);
      if (value < 0) throw const AppFailure(AppStrings.invalidResponse);
      return value;
    }

    final item = RefundRequest(
        id: positiveId(j, 'id'),
        version: number('version'),
        status: requiredField<String>(j, 'status'),
        requested: number('requestedAmount'),
        approved: number('approvedAmount'),
        completed: number('completedAmount'),
        released: number('releasedAmount'),
        outstanding: number('outstandingAmount'),
        bankCode: optionalText(j, 'destinationBankCode'),
        accountNumber: optionalText(j, 'destinationAccountNumber'),
        holderName: optionalText(j, 'destinationHolderName'),
        requestReason: optionalText(j, 'requestReason'),
        decisionReason: optionalText(j, 'decisionReason'));
    if (item.approved > item.requested ||
        item.approved - item.completed - item.released != item.outstanding) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    return item;
  }

  @override
  Future<PageData<RefundRequest>> refunds(int id, int page) async {
    await detail(id);
    return decodePage(
        await _get(ApiEndpoints.refundRequests(id), query: pageQuery(page)),
        _refund);
  }

  @override
  Future<RefundReceipt> refundReceipt(
      int donationId, int requestId, int transferId) async {
    if (requestId < 1 || transferId < 1) {
      throw const AppFailure(AppStrings.badRequest);
    }
    await detail(donationId);
    return decodeRefundReceipt(
        await _get(ApiEndpoints.refundReceipt(donationId, transferId)),
        requestId,
        transferId);
  }

  @override
  Future<RefundReceipt> updateRefundReceipt(
      int donationId, RefundReceipt current, RefundReceiptState state,
      {String? reason, int? proofId}) async {
    await detail(donationId);
    final note = reason?.trim();
    if ((proofId != null &&
            (proofId < 1 || state != RefundReceiptState.notReceived)) ||
        !current.allowed.contains(state) ||
        (state != RefundReceiptState.received &&
            (note == null ||
                note.isEmpty ||
                note.length > 2000 ||
                RegExp(r'[\x00-\x1f\x7f-\x9f]').hasMatch(note)))) {
      throw const AppFailure(AppStrings.badRequest);
    }
    final path = ApiEndpoints.refundReceipt(donationId, current.transferId);
    final body = <String, dynamic>{
      'expectedVersion': current.version,
      'state': state.code,
      if (state != RefundReceiptState.received) 'reason': note,
      if (proofId != null) 'proofId': proofId,
    };
    try {
      return await guard.send(
        slot:
            'refundReceipt.$userId.$clanId.$donationId.${current.transferId}.${current.version}',
        body: {'path': path, ...body},
        requireSession: _require,
        request: (key) async {
          final raw = await api.post(path, body, idempotencyKey: key);
          _require();
          return decodeRefundReceipt(
              raw, current.requestId, current.transferId);
        },
        definitelyRejected: (e) =>
            e is ApiError &&
            ([400, 403, 404, 415, 422].contains(e.status) ||
                e.code == 'DONATION_VERSION_CONFLICT' ||
                e.code == 'DONATION_STATE_CONFLICT'),
      );
    } on FinancialIntentBlocked {
      throw const DonationWriteFailure(DonationWriteProblem.unresolved);
    } on ApiError catch (e) {
      if (e.code == 'DONATION_VERSION_CONFLICT') {
        throw const DonationWriteFailure(DonationWriteProblem.staleVersion);
      }
      if ([400, 403, 404, 415, 422].contains(e.status) ||
          e.code == 'DONATION_STATE_CONFLICT') {
        throw DonationWriteFailure(DonationWriteProblem.rejected,
            message: e.message);
      }
      rethrow;
    }
  }

  @override
  Future<DonationProofTicket> reserveRefundDispute(
      int donationId, int transferId, PrivatePhoto photo) async {
    final donation = await detail(donationId);
    if (transferId < 1 ||
        donation.donorId != userId ||
        photo.bytes.length > 5242880) {
      throw const AppFailure(AppStrings.badRequest);
    }
    _require();
    final path = ApiEndpoints.refundReceipt(donationId, transferId);
    final data = jsonObject(await api.post('$path/proof-uploads', {
      'expectedVersion': donation.version,
      'mime': photo.mime,
      'sizeBytes': photo.bytes.length,
    }));
    _require();
    // Reuse the signed PUT ticket carrier; finalize uses the dispute endpoint only.
    return DonationProofTicket(
        id: positiveId(data, 'ticketId'),
        donationId: donationId,
        version: donation.version,
        purpose: DonationProofPurpose.receipt,
        file: decodeSignedPrivateFile(data, 'PUT', mime: photo.mime));
  }

  @override
  Future<int> finalizeRefundDispute(
      int transferId, DonationProofTicket ticket, PrivatePhoto photo) async {
    _require();
    final path = ApiEndpoints.refundReceipt(ticket.donationId, transferId);
    final data = jsonObject(await api.post(
        '$path/proof-uploads/${ticket.id}/finalize',
        {'expectedVersion': ticket.version}));
    _require();
    if (data['purpose'] != 'REFUND_DISPUTE' ||
        data['mime'] != photo.mime ||
        data['sizeBytes'] != photo.bytes.length) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return positiveId(data, 'id');
  }

  @override
  Future<SignedPrivateFile> downloadRefundDispute(
      int donationId, int transferId, int proofId) async {
    final path = ApiEndpoints.refundReceipt(donationId, transferId);
    final data = jsonObject(await _get('$path/proofs/$proofId/download'));
    if (positiveId(data, 'ticketId') != proofId) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return decodeSignedPrivateFile(data, 'GET');
  }

  @override
  Future<Donation> financialOperation(
      Donation donation, DonationOperationInput input) async {
    if (donation.clanId != clanId || !input.valid(donation)) {
      throw const AppFailure(AppStrings.badRequest);
    }
    final action = input.action;
    final donor = donation.donorId == userId;
    final owner = action.ownerOnly || !donor ? await isOwner() : false;
    if (!action.allows(donation, input.child, donor: donor, owner: owner)) {
      throw const AppFailure(AppStrings.forbidden);
    }
    final slot = _sandboxSlot(donation);
    if ((action == DonationOperation.releaseRefund ||
            action == DonationOperation.recordRefund) &&
        await guard.store.read(slot) == null) {
      // A new intent needs preflight; exact replays reach the idempotency handler.
      try {
        final attempts = await _refundAttempts(donation, input.child!);
        if (attempts.any((item) => item.status != 'CONFIRMED')) {
          throw const DonationWriteFailure(DonationWriteProblem.rejected,
              message: AppStrings.sandboxRefundBlocked);
        }
      } on DonationWriteFailure {
        rethrow;
      } catch (_) {
        throw const DonationWriteFailure(DonationWriteProblem.rejected,
            message: AppStrings.sandboxRefundBlocked);
      }
    }
    _require();
    final path = switch (action) {
      DonationOperation.requestRefund =>
        ApiEndpoints.refundRequests(donation.id),
      DonationOperation.approveRefund ||
      DonationOperation.rejectRefund =>
        ApiEndpoints.refundCommand(donation.id, input.child!.id, 'review'),
      DonationOperation.withdrawRefund =>
        ApiEndpoints.refundCommand(donation.id, input.child!.id, 'withdraw'),
      DonationOperation.releaseRefund =>
        ApiEndpoints.refundCommand(donation.id, input.child!.id, 'release'),
      DonationOperation.rejectClaim ||
      DonationOperation.confirmClaim =>
        ApiEndpoints.donationReviews(donation.id),
      DonationOperation.recordRefund =>
        ApiEndpoints.refundCommand(donation.id, input.child!.id, 'transfers'),
      DonationOperation.openIssue => ApiEndpoints.donationIssues(donation.id),
    };
    final body = <String, dynamic>{
      'expectedVersion': donation.version,
      if (action.childRequired) 'expectedRequestVersion': input.child!.version,
      'reason': input.reason.trim(),
      if (action == DonationOperation.requestRefund ||
          action == DonationOperation.approveRefund)
        'amount': input.amount,
      if (action == DonationOperation.requestRefund) ...{
        'destinationBankCode': input.bankCode,
        'destinationAccountNumber': input.accountNumber,
        'destinationHolderName': input.holderName,
      },
      if (action == DonationOperation.approveRefund) 'decision': 'APPROVE',
      if (action == DonationOperation.rejectRefund) 'decision': 'REJECT',
      if (action == DonationOperation.rejectClaim) 'decision': 'REJECT_CLAIM',
      if (action == DonationOperation.confirmClaim)
        'decision': 'CONFIRM_RECEIPT',
      if (action == DonationOperation.confirmClaim ||
          action == DonationOperation.recordRefund) ...{
        'amount': input.amount,
        'proofId': input.proofId,
        'bankReference': input.bankReference,
        'bankOccurredAt': input.bankOccurredAt,
        if (action == DonationOperation.confirmClaim &&
            input.mismatchConsentId != null)
          'mismatchConsentId': input.mismatchConsentId,
      },
      if (action == DonationOperation.releaseRefund)
        'noOutstandingTransfer': true,
    };
    try {
      return await guard.send(
        slot: slot,
        body: {'path': path, ...body},
        requireSession: _require,
        request: (key) async {
          final raw =
              jsonObject(await api.post(path, body, idempotencyKey: key));
          _require();
          final result = decodeDonation(jsonObject(raw['donation']));
          if (result.id != donation.id ||
              result.clanId != clanId ||
              result.donorId != donation.donorId ||
              result.version < donation.version) {
            throw const AppFailure(AppStrings.scopeMismatch);
          }
          return result;
        },
        definitelyRejected: (e) =>
            e is ApiError &&
            ([400, 403, 404, 415, 422].contains(e.status) ||
                e.code == 'DONATION_VERSION_CONFLICT' ||
                e.code == 'DONATION_STATE_CONFLICT'),
      );
    } on FinancialIntentBlocked {
      throw const DonationWriteFailure(DonationWriteProblem.unresolved);
    } on ApiError catch (e) {
      if (e.code == 'DONATION_VERSION_CONFLICT') {
        throw const DonationWriteFailure(DonationWriteProblem.staleVersion);
      }
      if ([400, 403, 404, 415, 422].contains(e.status) ||
          e.code == 'DONATION_STATE_CONFLICT') {
        throw DonationWriteFailure(DonationWriteProblem.rejected,
            message: e.message);
      }
      rethrow;
    }
  }

  @override
  Future<DonationProofTicket> reserveProof(
      Donation donation, DonationProofPurpose purpose, PrivatePhoto photo,
      {int? refundId}) async {
    if (donation.clanId != clanId ||
        donation.origin != 'MVP_RECORDED' ||
        photo.bytes.length > 5242880 ||
        (purpose == DonationProofPurpose.refund) != (refundId != null) ||
        ((purpose == DonationProofPurpose.receipt ||
                purpose == DonationProofPurpose.review) &&
            !donation.pending)) {
      throw const AppFailure(AppStrings.badRequest);
    }
    if (purpose.donor ? donation.donorId != userId : !await isOwner()) {
      throw const AppFailure(AppStrings.forbidden);
    }
    _require();
    final data = jsonObject(await api
        .post(ApiEndpoints.donationProofUploads(donation.id, purpose.donor), {
      'expectedVersion': donation.version,
      'mime': photo.mime,
      'sizeBytes': photo.bytes.length,
      if (!purpose.donor) 'purpose': purpose.wire,
      if (refundId != null) 'refundRequestId': refundId,
    }));
    _require();
    return DonationProofTicket(
        id: positiveId(data, 'ticketId'),
        donationId: donation.id,
        version: donation.version,
        purpose: purpose,
        refundId: refundId,
        file: decodeSignedPrivateFile(data, 'PUT', mime: photo.mime));
  }

  @override
  Future<void> uploadProof(
      DonationProofTicket ticket, PrivatePhoto photo) async {
    _require();
    if (!ticket.file.fresh ||
        ticket.file.method != 'PUT' ||
        ticket.file.headers['content-type'] != photo.mime ||
        photo.bytes.length > 5242880) {
      throw const AppFailure(AppStrings.mediaStorageUnavailable);
    }
    await api.putSignedPhoto(ticket.file.url, photo.bytes, ticket.file.headers);
    _require();
  }

  @override
  Future<DonationProof> finalizeProof(
      DonationProofTicket ticket, PrivatePhoto photo) async {
    _require();
    final data = jsonObject(await api.post(
        ApiEndpoints.donationProofFinalize(
            ticket.donationId, ticket.purpose.donor, ticket.id),
        {'expectedVersion': ticket.version}));
    _require();
    if (data['purpose'] != ticket.purpose.wire ||
        data['refundRequestId'] != ticket.refundId ||
        data['mime'] != photo.mime ||
        data['sizeBytes'] != photo.bytes.length) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return DonationProof(
        id: positiveId(data, 'id'),
        donationId: ticket.donationId,
        purpose: ticket.purpose,
        refundId: ticket.refundId);
  }

  @override
  Future<SignedPrivateFile> downloadProof(DonationProof proof) async {
    final data = jsonObject(await _get(ApiEndpoints.donationProofDownload(
        proof.donationId, proof.purpose.donor, proof.id)));
    if (positiveId(data, 'ticketId') != proof.id) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return decodeSignedPrivateFile(data, 'GET');
  }

  @override
  Future<DonationInstructions> instructions(int id) async {
    final d = await detail(id);
    if (d.donorId != userId || !d.pending) {
      throw const AppFailure(AppStrings.conflict);
    }
    final value = decodeInstructions(
        jsonObject(await _get(ApiEndpoints.donationInstructions(id))));
    if (value.amount != d.declaredAmount) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    return value;
  }

  @override
  Future<PageData<DonationEntry>> history(int id, int page) async {
    await detail(id);
    return decodePage(
        await _get(ApiEndpoints.donationHistory(id), query: pageQuery(page)),
        decodeDonationEntry);
  }

  /// Owner-only capability for initiating sandbox refunds, not payments.
  @override
  Future<bool> sandboxAvailable(Donation donation) async {
    _require();
    if (donation.clanId != clanId ||
        donation.origin != 'MVP_RECORDED' ||
        donation.campaignId == null) {
      return false;
    }
    try {
      final hub = jsonObject(await _get(ApiEndpoints.bankHub(clanId)));
      if (!sandboxHubEnabled(hub)) return false;
      final campaign = await this.campaign(donation.campaignId!);
      if (campaign.financePlanId != null) {
        if (campaign.eventId == null) return false;
        final plan = await RestEventFinanceRepository(
                api, clanId, campaign.eventId!, userId)
            .plan();
        if (plan.id != campaign.financePlanId ||
            plan.environment != 'SANDBOX') {
          return false;
        }
      }
      _require();
      return true;
    } on ApiError catch (cause) {
      if (cause.status == 403 || cause.status == 404) return false;
      rethrow;
    } on FinancePlanUnavailable {
      return false;
    }
  }

  Future<void> _sandboxRequired(Donation donation) async {
    if (!await sandboxAvailable(donation)) {
      throw const DonationWriteFailure(DonationWriteProblem.rejected,
          message: AppStrings.sandboxUnavailable);
    }
  }

  @override
  Future<SandboxState> sandboxPayment(Donation donation) async {
    _require();
    if (donation.clanId != clanId ||
        donation.donorId != userId ||
        donation.origin != 'MVP_RECORDED') {
      throw const AppFailure(AppStrings.forbidden);
    }
    // The donor-only GET is the authoritative read capability.
    final result = decodeSandboxPaymentState(jsonObject(
        await _get(ApiEndpoints.donationSandboxPayment(donation.id))));
    for (final attempt in result.attempts) {
      if (attempt.amount != donation.declaredAmount) {
        throw const AppFailure(AppStrings.invalidResponse);
      }
    }
    return result;
  }

  @override
  Future<SandboxState> sandboxRefunds(
      Donation donation, RefundRequest request) async {
    await _sandboxRequired(donation);
    return SandboxState(
        enabled: true, attempts: await _refundAttempts(donation, request));
  }

  // Historical attempts can block manual recording after an environment change.
  @override
  Future<List<SandboxAttempt>> refundAttempts(
      Donation donation, RefundRequest request) async {
    if (donation.clanId != clanId ||
        donation.origin != 'MVP_RECORDED' ||
        !await isOwner()) {
      throw const AppFailure(AppStrings.forbidden);
    }
    return _refundAttempts(donation, request);
  }

  Future<List<SandboxAttempt>> _refundAttempts(
      Donation donation, RefundRequest request) async {
    final raw =
        await _get(ApiEndpoints.donationSandboxRefund(donation.id, request.id));
    if (raw is! List) throw const AppFailure(AppStrings.invalidResponse);
    return List.unmodifiable(
        raw.map((item) => decodeSandboxRefund(jsonObject(item), request.id)));
  }

  String _sandboxSlot(Donation donation) =>
      'operation.$userId.$clanId.${donation.id}';

  Future<void> _sandboxSend(
      Donation donation,
      String path,
      Map<String, dynamic> body,
      SandboxAttempt Function(Map<String, dynamic>) decode,
      int expectedAmount) async {
    _require();
    try {
      await guard.send<void>(
          slot: _sandboxSlot(donation),
          body: {'path': path, ...body},
          requireSession: _require,
          request: (key) async {
            final result = decode(
                jsonObject(await api.post(path, body, idempotencyKey: key)));
            _require();
            if (result.amount != expectedAmount) {
              throw const AppFailure(AppStrings.invalidResponse);
            }
          },
          definitelyRejected: (cause) =>
              cause is ApiError &&
              (const {400, 403, 404, 415, 422}.contains(cause.status) ||
                  cause.code == 'DONATION_VERSION_CONFLICT' ||
                  cause.code == 'DONATION_STATE_CONFLICT'));
    } on FinancialIntentBlocked {
      throw const DonationWriteFailure(DonationWriteProblem.unresolved);
    } on ApiError catch (cause) {
      if (cause.code == 'DONATION_VERSION_CONFLICT') {
        throw const DonationWriteFailure(DonationWriteProblem.staleVersion);
      }
      if (const {400, 403, 404, 415, 422}.contains(cause.status) ||
          cause.code == 'DONATION_STATE_CONFLICT') {
        throw DonationWriteFailure(DonationWriteProblem.rejected,
            message: cause.message);
      }
      rethrow;
    }
  }

  @override
  Future<void> simulatePayment(Donation donation) async {
    if (donation.donorId != userId || !donation.pending) {
      throw const DonationWriteFailure(DonationWriteProblem.rejected,
          message: AppStrings.badRequest);
    }
    final state = await sandboxPayment(donation);
    final pending = await guard.store.read(_sandboxSlot(donation));
    _require();
    if (!state.enabled || (!state.paymentReady && pending == null)) {
      throw const DonationWriteFailure(DonationWriteProblem.rejected,
          message: AppStrings.conflict);
    }
    await _sandboxSend(
        donation,
        ApiEndpoints.donationSandboxPayment(donation.id),
        {'expectedVersion': donation.version},
        decodeSandboxPayment,
        donation.declaredAmount);
  }

  @override
  Future<void> simulateRefund(
      Donation donation, RefundRequest request, int amount) async {
    if (!request.reserved ||
        amount < 1 ||
        amount > request.outstanding ||
        amount > DonationInput.maxAmount) {
      throw const DonationWriteFailure(DonationWriteProblem.rejected,
          message: AppStrings.badRequest);
    }
    final state = await sandboxRefunds(donation, request);
    final pending = await guard.store.read(_sandboxSlot(donation));
    _require();
    if (!state.enabled || (!state.refundReady && pending == null)) {
      throw const DonationWriteFailure(DonationWriteProblem.rejected,
          message: AppStrings.conflict);
    }
    await _sandboxSend(
        donation,
        ApiEndpoints.donationSandboxRefund(donation.id, request.id),
        {
          'expectedVersion': donation.version,
          'expectedRequestVersion': request.version,
          'amount': amount
        },
        (j) => decodeSandboxRefund(j, request.id),
        amount);
  }
}
