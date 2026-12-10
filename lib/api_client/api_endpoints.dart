abstract final class ApiEndpoints {
  static const presignedUpload = '/storage/presigned-upload-url';
  static String mediaAssets(int clanId) => '${clan(clanId)}/media-assets';
  static String mediaAlbums(int clanId) => '${clan(clanId)}/media-albums';
  static String mediaAlbum(int clanId, int id) => '${mediaAlbums(clanId)}/$id';
  static String clanReports(int clanId) => '${clan(clanId)}/reports';
  static String clanWebsite(int clanId) => '${clan(clanId)}/website';
  static String clanWebsiteContent(int clanId) =>
      '${clanWebsite(clanId)}/content';
  static const myReports = '/reports/me';
  static String myReport(int id) => '$myReports/$id';
  static String clanReport(int clanId, int id) => '${clanReports(clanId)}/$id';
  static String treeProposals(int treeId) => '${familyTree(treeId)}/proposals';
  static String publicAlbums(String slug) =>
      '/public/clan-websites/${Uri.encodeComponent(slug)}/albums';
  static String publicAlbum(String slug, int id) => '${publicAlbums(slug)}/$id';
  static String restorationUploads(int clanId) =>
      '${clan(clanId)}/restoration-uploads';
  static String restorationUpload(int clanId, int id) =>
      '${restorationUploads(clanId)}/$id';
  static String finalizeRestoration(int clanId, int id) =>
      '${restorationUploads(clanId)}/$id/finalize';
  static String restorationRequests(int clanId) =>
      '${clan(clanId)}/restoration-requests';
  static String restorationRequest(int clanId, int id) =>
      '${restorationRequests(clanId)}/$id';
  static String restorationResult(int clanId, int id) =>
      '${restorationRequest(clanId, id)}/result';
  static String restorationOriginal(int clanId, int id) =>
      '${restorationRequest(clanId, id)}/original';
  static String cancelRestoration(int clanId, int id) =>
      '${restorationRequest(clanId, id)}/cancel';
  static String restorationUsage(int clanId) =>
      '${clan(clanId)}/restoration-usage';

  static String fundAccounts(int clanId) => '${clan(clanId)}/fund-accounts';
  static String fundAccount(int clanId, int id) =>
      '${fundAccounts(clanId)}/$id';
  static String donationCampaigns(int clanId) =>
      '${clan(clanId)}/donation-campaigns';
  static String donationCampaign(int clanId, int id) =>
      '${donationCampaigns(clanId)}/$id';
  static String campaignCommand(int clanId, int id, String action) =>
      '${donationCampaign(clanId, id)}/$action';
  static String donationSummary(int clanId, int id) =>
      '${donationCampaign(clanId, id)}/summary';
  static String createDonation(int clanId, int id) =>
      '${donationCampaign(clanId, id)}/donations';
  static const myDonations = '/donations/me';
  static String donationBankTransactions(int clanId) =>
      '${clan(clanId)}/donation-bank-transactions';
  static String donationBankReview(int clanId, int id) =>
      '${donationBankTransactions(clanId)}/$id/review';
  static String donationLedger(int clanId) => '${clan(clanId)}/donations';
  static const donationNotices = '/donations/notifications';
  static const donationUnread = '$donationNotices/unread-count';
  static String donationNoticeRead(int id) => '$donationNotices/$id/read';
  static String donation(int id) => '/donations/$id';
  static String donationInstructions(int id) =>
      '${donation(id)}/transfer-instructions';
  static String donationHistory(int id) => '${donation(id)}/history';
  static String refundReceipt(int id, int transferId) =>
      '${donation(id)}/refund-transfers/$transferId/receipt';
  static String refundRequests(int id) => '${donation(id)}/refund-requests';
  static String refundCommand(int id, int child, String action) =>
      '${refundRequests(id)}/$child/$action';
  static String donationReviews(int id) => '${donation(id)}/reviews';
  static String donationSandboxPayment(int id) =>
      '${donation(id)}/sandbox-payments';
  static String donationSandboxRefund(int id, int requestId) =>
      refundCommand(id, requestId, 'sandbox-transfers');
  static String donationProofUploads(int id, bool receipt) =>
      '${donation(id)}/${receipt ? 'receipt-uploads' : 'proof-uploads'}';
  static String donationProofFinalize(int id, bool receipt, int ticket) =>
      '${donationProofUploads(id, receipt)}/$ticket/finalize';
  static String donationProofDownload(int id, bool receipt, int proof) =>
      '${donation(id)}/${receipt ? 'receipts' : 'proofs'}/$proof/download';
  static String donationIssues(int id) => '${donation(id)}/issues';

  static String finance(int clanId, int eventId) =>
      '${event(clanId, eventId)}/finance';
  static String financePlan(int clanId, int eventId) =>
      '${finance(clanId, eventId)}/plan';
  static String financeReport(int clanId, int eventId) =>
      '${finance(clanId, eventId)}/report';
  static String financeCashDetail(int clanId, int eventId, int id) =>
      '${finance(clanId, eventId)}/cash-contributions/$id';
  static String financeExpenseDetail(int clanId, int eventId, int id) =>
      '${financeExpenses(clanId, eventId)}/$id';
  static String financeProofDownload(int clanId, int eventId, int id) =>
      '${finance(clanId, eventId)}/proofs/$id/download';
  static String financeBook(int clanId, int eventId, String name) =>
      '${finance(clanId, eventId)}/$name';
  static String financeMyCash(int clanId, int eventId) =>
      '${finance(clanId, eventId)}/cash-contributions/me';
  static String financeExpenses(int clanId, int eventId) =>
      '${finance(clanId, eventId)}/expenses';

  static String bankHub(int clanId) => '${clan(clanId)}/bank-hub';
  static String bankHubAccounts(int clanId) => '${bankHub(clanId)}/accounts';
  static String bankHubLink(int clanId) => '${bankHub(clanId)}/link-tokens';
  static String bankHubRefresh(int clanId, int id) =>
      '${bankHubAccounts(clanId)}/$id/refresh';

  static const login = '/auth/login';
  static const register = '/auth/register';
  static const verifyEmail = '/auth/verify-email';
  static const resendVerificationOtp = '/auth/resend-verification-otp';
  static const forgotPassword = '/auth/forgot-password';
  static const verifyResetOtp = '/auth/verify-reset-otp';
  static const resetPassword = '/auth/reset-password';
  static const googleLogin = '/auth/google';
  static const googleLink = '/auth/google/link';
  static const refresh = '/auth/refresh';
  static const logout = '/auth/logout';
  static const account = '/users/me';
  static const changePassword = '/users/me/password';
  static const phoneOtp = '/users/me/phone/otp';
  static const phoneVerify = '/users/me/phone/verify';
  static const invitations = '/invitations';
  static const myInvitations = '/invitations/me';
  static String invitationByCode(String code) =>
      '$invitations/code/${Uri.encodeComponent(code)}';
  static String acceptInvitation(String code) =>
      '${invitationByCode(code)}/accept';
  static String declineInvitation(String code) =>
      '${invitationByCode(code)}/decline';
  static const clans = '/clans';
  static const trees = '/family-trees';
  static String familyTree(int treeId) => '$trees/$treeId';
  static String familyTreeGraph(int treeId) => '${familyTree(treeId)}/graph';
  static String familyTreeBranchOverview(int treeId) =>
      '${familyTree(treeId)}/branch-graph';
  static String familyTreeBranchGraph(int treeId, int branchId) =>
      '${familyTree(treeId)}/branches/$branchId/graph';
  static String familyTreeBranchMember(int treeId, int memberId) =>
      '${familyTreeBranchOverview(treeId)}/members/$memberId/expand';
  static String familyTreeSearch(int treeId) =>
      '${familyTree(treeId)}/members/search';
  static String familyTreeKinship(int treeId) =>
      '${familyTree(treeId)}/kinship';
  static String familyTreeEvidence(int treeId) =>
      '${familyTree(treeId)}/evidence';
  static String familyTreeEvidenceDownload(int treeId, int evidenceId) =>
      '${familyTreeEvidence(treeId)}/$evidenceId/download-url';

  static String clan(int id) => '$clans/$id';
  static String eventMedia(int clanId, int eventId) =>
      '${event(clanId, eventId)}/media';
  static String events(int clanId) => '${clan(clanId)}/events';

  static String event(int clanId, int id) => '${events(clanId)}/$id';
  static String publishEvent(int clanId, int id) =>
      '${event(clanId, id)}/publish';
  static String cancelEvent(int clanId, int id) =>
      '${event(clanId, id)}/cancel';
  static String clanAccounts(int clanId) => '${clan(clanId)}/members';
  static String clanMembers(int clanId) => '${clan(clanId)}/family-members';
  static String responsible(int clanId) =>
      '${events(clanId)}/responsible-candidates';
  static String locations(int clanId) => '${clan(clanId)}/locations';
  static String location(int clanId, int id) => '${locations(clanId)}/$id';
  static String anniversary(int clanId, int memberId) =>
      '${clanAccounts(clanId)}/$memberId/anniversaries';
  static String reminders(int clanId, int eventId) =>
      '${event(clanId, eventId)}/notification-rules';
  static String familyMember(int id) => '/family-members/$id';
  static const mapAutocomplete = '/maps/places/autocomplete';
  static const mapDetail = '/maps/places/detail';
  static const notifications = '/notifications';
  static String notificationRead(int id) => '$notifications/$id/read';
  static const notificationPreferences = '$notifications/preferences';
  static String notificationPreference(String type) =>
      '$notificationPreferences/$type';
  static String guestEvents(String slug) =>
      '/public/clan-websites/${Uri.encodeComponent(slug)}/events';
  static String guestAccess(String slug) =>
      '/public/clan-websites/${Uri.encodeComponent(slug)}/access';
}
