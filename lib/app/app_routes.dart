abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';
  static const verifyEmail = '/verify-email';
  static const forgotPassword = '/forgot-password';
  static const emailParam = 'email';
  static const noticeParam = 'notice';
  static String verifyEmailFor(String email) =>
      '$verifyEmail?$emailParam=${Uri.encodeQueryComponent(email)}';
  static String loginWithNotice(String notice) =>
      '$login?$noticeParam=${Uri.encodeQueryComponent(notice)}';
  static const editProfile = '/profile/edit';
  static const changePassword = '/profile/password';
  static const phoneVerify = '/profile/phone';
  static const clans = '/clans';
  static const joinClan = '/clans/join';
  static const joinClanChild = 'join';
  static const selectionParam = 'selection';
  static const clansUnavailable = '$clans?$selectionParam=unavailable';
  static const clansRetry = '$clans?$selectionParam=retry';
  static const clanChild = ':id';
  static const clanIdParam = 'id';

  static String workspace(int clanId) => '$clans/$clanId';
  static const workspaceTabParam = 'tab';
  static const eventsTab = 'events';
  static const clansForEvents = '$clans?$workspaceTabParam=$eventsTab';
  static String workspaceEvents(int clanId) =>
      '${workspace(clanId)}?$workspaceTabParam=$eventsTab';

  static const bankHubChild = 'bank-hub';
  static const bankTransactionsChild = 'bank-transactions';
  static String bankTransactions(int clanId) =>
      '${donations(clanId)}/$bankTransactionsChild';
  static String bankHub(int clanId) => '${donations(clanId)}/$bankHubChild';
  static const donationListChild = 'donations';
  static const fundAccountsChild = 'fund-accounts';
  static const campaignCreateChild = 'campaign-new';
  static const campaignEditChild = 'campaign/:campaignId/edit';
  static String fundAccounts(int clanId) =>
      '${donations(clanId)}/$fundAccountsChild';
  static String campaignCreate(int clanId, {int? eventId}) =>
      '${donations(clanId)}/$campaignCreateChild${eventId == null ? '' : '?$donationEventParam=$eventId'}';
  static String campaignEdit(int clanId, int id) =>
      '${donationCampaign(clanId, id)}/edit';
  static const donationLedgerChild = 'ledger';
  static String donationLedger(int clanId) =>
      '${donations(clanId)}/$donationLedgerChild';
  static const donationCampaignChild = 'campaign/:campaignId';
  static const donationDetailChild = 'receipt/:donationId';
  static const campaignIdParam = 'campaignId';
  static const donationIdParam = 'donationId';
  static const donationEventParam = 'eventId';
  static String donations(int clanId, {int? eventId}) =>
      '${workspace(clanId)}/$donationListChild${eventId == null ? '' : '?$donationEventParam=$eventId'}';
  static String donationCampaign(int clanId, int id) =>
      '${donations(clanId)}/campaign/$id';
  static String donationDetail(int clanId, int id) =>
      '${donations(clanId)}/receipt/$id';

  static const subscriptionChild = 'subscription';
  static String subscription(int clanId) =>
      '${workspace(clanId)}/$subscriptionChild';

  static const photoLibraryChild = 'photos';
  static const restorationChild = 'photo-restoration';
  static const feedbackChild = 'feedback';
  static String photoLibrary(int clanId) =>
      '${workspace(clanId)}/$photoLibraryChild';
  static String restoration(int clanId) =>
      '${workspace(clanId)}/$restorationChild';
  static String feedback(int clanId) => '${workspace(clanId)}/$feedbackChild';

  static const locationsChild = 'locations';
  static String locations(int clanId) => '${workspace(clanId)}/$locationsChild';
  static const eventCreateChild = 'events/new';
  static const eventDetailChild = 'events/:eventId';
  static const eventEditChild = 'edit';
  static const eventMediaChild = 'media';
  static String eventMedia(int clanId, int eventId) =>
      '${eventDetail(clanId, eventId)}/$eventMediaChild';
  static const eventFinanceChild = 'finance';
  static const eventFinanceManageChild = 'finance-manage';
  static String eventFinanceManage(int clanId, int eventId) =>
      '${eventDetail(clanId, eventId)}/$eventFinanceManageChild';
  static String eventFinance(int clanId, int eventId) =>
      '${eventDetail(clanId, eventId)}/$eventFinanceChild';
  static const guestRoute = '/families/:slug';
  static const guestSlugParam = 'slug';
  static const guestAlbumsChild = 'photos';
  static String guestAlbums(String slug) =>
      '${guestEvents(slug)}/$guestAlbumsChild';
  static String guestEvents(String slug) =>
      '/families/${Uri.encodeComponent(slug)}';
  static const notifications = '/notifications';
  static const donationNotices = '/donation-notices';
  static const donationOperationsRoute = '/donation-operations/:id/:donationId';
  static const refundRequestIdParam = 'refundRequestId';
  static const issueIdParam = 'issueId';
  static String donationOperations(int clanId, int id,
          {int? refundRequestId}) =>
      '/donation-operations/$clanId/$id${refundRequestId == null ? '' : '?$refundRequestIdParam=$refundRequestId'}';
  static const noticeReceiptChild = ':id/receipt/:donationId';
  static String noticeReceipt(int clanId, int id, {int? issueId}) =>
      '$donationNotices/$clanId/receipt/$id${issueId == null ? '' : '?$issueIdParam=$issueId'}';
  static const noticeCampaignChild = ':id/campaign/:campaignId';
  static String noticeCampaign(int clanId, int id) =>
      '$donationNotices/$clanId/campaign/$id';
  static const eventInboxChild = 'event-notifications';
  static const eventIdParam = 'eventId';
  static String eventCreate(int clanId) =>
      '${workspace(clanId)}/$eventCreateChild';
  static String eventDetail(int clanId, int eventId) =>
      '${workspace(clanId)}/events/$eventId';
  static String eventEdit(int clanId, int eventId) =>
      '${eventDetail(clanId, eventId)}/$eventEditChild';
  static String eventInbox(int clanId) => notifications;

  // Nhóm 2: Cây gia phả
  static const treeIdParam = 'treeId';
  static const memberIdParam = 'memberId';
  static const focusMemberParam = 'focus';
  static const fromMemberParam = 'from';
  static const treeDetailChild = 'trees/:treeId';
  static const treeSearchChild = 'search';
  static const treeKinshipChild = 'kinship';
  static const treeMemberDetailChild = 'members/:memberId';

  static String familyTree(int clanId, int treeId, {int? focusMemberId}) {
    final base = '${workspace(clanId)}/trees/$treeId';
    if (focusMemberId == null) {
      return base;
    }
    return '$base?$focusMemberParam=$focusMemberId';
  }

  static String treeSearch(int clanId, int treeId) =>
      '${workspace(clanId)}/trees/$treeId/$treeSearchChild';

  static String treeKinship(int clanId, int treeId, {int? fromMemberId}) {
    final base = '${workspace(clanId)}/trees/$treeId/$treeKinshipChild';
    if (fromMemberId == null) {
      return base;
    }
    return '$base?$fromMemberParam=$fromMemberId';
  }

  static String memberDetail(int clanId, int treeId, int memberId) =>
      '${workspace(clanId)}/trees/$treeId/members/$memberId';
}
