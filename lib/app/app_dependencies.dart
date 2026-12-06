import '../api_client/api_client.dart';
import '../data/repositories/rest_subscription_repository.dart';
import '../domain/repositories/subscription_repository.dart';
import '../data/repositories/native_google_identity_provider.dart';
import '../domain/repositories/account_repository.dart';
import '../domain/repositories/auth_flow_repository.dart';
import '../domain/repositories/genealogy_repository.dart';
import '../domain/repositories/invitation_repository.dart';
import '../data/repositories/rest_account_repository.dart';
import '../data/repositories/rest_auth_flow_repository.dart';
import '../data/repositories/rest_genealogy_repository.dart';
import '../data/repositories/rest_invitation_repository.dart';
import '../domain/repositories/event_media_repository.dart';
import '../data/repositories/rest_event_media_repository.dart';
import '../domain/repositories/finance_management_repository.dart';
import '../data/repositories/rest_finance_management_repository.dart';
import '../data/repositories/rest_donation_configuration_repository.dart';
import '../domain/repositories/donation_configuration_repository.dart';
import '../data/repositories/rest_donation_notice_repository.dart';
import '../domain/repositories/donation_notice_repository.dart';
import '../domain/repositories/bank_hub_repository.dart';
import '../data/repositories/rest_bank_hub_repository.dart';
import '../domain/repositories/event_finance_repository.dart';
import '../data/repositories/rest_event_finance_repository.dart';
import '../session_store/financial_intent_store.dart';
import '../data/repositories/rest_donation_repository.dart';
import '../domain/repositories/donation_repository.dart';
import '../data/repositories/rest_member_tools_repository.dart';
import '../domain/repositories/member_tools_repository.dart';
import '../domain/repositories/request_center_repository.dart';
import '../data/repositories/rest_request_center_repository.dart';
import '../domain/repositories/guest_event_repository.dart';
import '../data/repositories/rest_guest_event_repository.dart';
import '../application/auth/auth_controller.dart';
import '../data/rest_repositories.dart';
import '../data/repositories/rest_event_feature_repository.dart';
import '../domain/repositories/event_feature_repository.dart';
import '../domain/repositories.dart';
import '../session_store/session_store.dart';
import '../session_store/clan_selection_store.dart';

class AppDependencies {
  AppDependencies({SessionStore? store, ClanSelectionStore? selectionStore})
      : clanSelection = selectionStore ?? const SecureClanSelectionStore() {
    api = ApiClient(store ?? SecureSessionStore());
    authFlow = RestAuthFlowRepository(api);
    auth = AuthController(RestAuthRepository(api),
        authFlow: authFlow, googleProvider: NativeGoogleIdentityProvider());
    account = RestAccountRepository(api);
    invitations = RestInvitationRepository(api);
    api.onExpired = auth.expired;
    clans = RestClanRepository(api);
    trees = RestFamilyTreeRepository(api);
    genealogy = RestGenealogyRepository(api);
    events = RestEventRepository(api);
    eventFeatures = RestEventFeatureRepository(api);
    memberTools = RestMemberToolsRepository(api);
    guestEvents = RestGuestEventRepository(api);
  }

  final ClanSelectionStore clanSelection;

  final _financialGuard =
      FinancialIntentGuard(const SecureFinancialIntentStore());
  RequestCenterRepository requests(int clanId) =>
      RestRequestCenterRepository(api, clanId);

  SubscriptionRepository subscription(int clanId, int userId) =>
      RestSubscriptionRepository(api, _financialGuard, clanId, userId);

  DonationRepository donations(int clanId, int userId) =>
      RestDonationRepository(api, _financialGuard, clanId, userId);

  DonationConfigurationRepository donationConfiguration(int clanId) =>
      RestDonationConfigurationRepository(api, clanId);

  EventFinanceRepository eventFinance(int clanId, int eventId, int userId) =>
      RestEventFinanceRepository(api, clanId, eventId, userId);

  FinanceManagementRepository financeManagement(
          int clanId, int eventId, int userId) =>
      RestFinanceManagementRepository(
          api, _financialGuard, clanId, eventId, userId);

  EventMediaRepository eventMedia(int clanId, int eventId) =>
      RestEventMediaRepository(api, clanId, eventId);
  DonationNoticeRepository donationNotices() =>
      RestDonationNoticeRepository(api);

  BankHubRepository bankHub(int clanId) => RestBankHubRepository(api, clanId);

  late final ApiClient api;
  late final MemberToolsRepository memberTools;
  late final AuthController auth;
  late final AuthFlowRepository authFlow;
  late final AccountRepository account;
  late final InvitationRepository invitations;
  late final ClanRepository clans;
  late final FamilyTreeRepository trees;
  late final GenealogyRepository genealogy;
  late final EventRepository events;
  late final EventFeatureRepository eventFeatures;
  late final GuestEventRepository guestEvents;

  void dispose() {
    api.onExpired = null;
    auth.dispose();
  }
}
