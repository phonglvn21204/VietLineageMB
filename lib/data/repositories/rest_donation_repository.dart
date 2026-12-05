import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../api_client/api_error.dart';
import '../../domain/failure.dart';
import '../../domain/models/donation.dart';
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
import '../mappers/private_photo_mapper.dart';
import '../mappers/json_reader.dart';

class RestDonationRepository implements DonationRepository {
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
        slot: 'operation.$userId.$clanId.${donation.id}',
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
}
