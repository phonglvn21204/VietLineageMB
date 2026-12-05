import '../models/donation.dart';
import '../models/donation_operation.dart';
import '../models/donation_proof.dart';
import '../models/private_photo.dart';
import '../models/bank_transaction.dart';
import '../models/page_data.dart';

/// A repository instance is bound to a single authenticated account and clan.
abstract interface class DonationRepository {
  int get clanId;
  int get userId;
  bool get sessionActive;
  Future<bool> isOwner();
  Future<PageData<DonationCampaign>> campaigns(int page);
  Future<DonationCampaign> campaign(int id);
  Future<DonationSummary> summary(int id);
  Future<DonationCampaign> command(
      DonationCampaign current, CampaignAction action,
      {String? reason});
  Future<Donation> create(int campaignId, DonationInput input);
  Future<PageData<Donation>> mine(int page);
  Future<PageData<Donation>> ledger(int page);
  Future<PageData<BankTransaction>> bankTransactions(int page);
  Future<BankTransaction> reviewBank(BankTransaction transaction, String reason,
      {int? donationId});
  Future<Donation> detail(int id);
  Future<PageData<RefundRequest>> refunds(int id, int page);
  Future<Donation> financialOperation(
      Donation donation, DonationOperationInput input);
  Future<DonationProofTicket> reserveProof(
      Donation donation, DonationProofPurpose purpose, PrivatePhoto photo,
      {int? refundId});
  Future<void> uploadProof(DonationProofTicket ticket, PrivatePhoto photo);
  Future<DonationProof> finalizeProof(
      DonationProofTicket ticket, PrivatePhoto photo);
  Future<SignedPrivateFile> downloadProof(DonationProof proof);
  Future<DonationInstructions> instructions(int id);
  Future<PageData<DonationEntry>> history(int id, int page);
}

enum DonationWriteProblem { staleVersion, unresolved, rejected }

class DonationWriteFailure implements Exception {
  const DonationWriteFailure(this.problem, {this.message});
  final DonationWriteProblem problem;
  final String? message;
}
