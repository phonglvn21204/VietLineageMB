import '../models/donation.dart';
import '../models/donation_configuration.dart';
import '../models/page_data.dart';

abstract interface class DonationConfigurationRepository {
  int get clanId;
  bool get sessionActive;
  Future<bool> isOwner();
  Future<PageData<FundAccount>> funds(int page);
  Future<FundAccount> saveFund(FundAccountInput input, {FundAccount? original});
  Future<DonationCampaign> campaign(int id);
  Future<DonationCampaign> saveCampaign(CampaignInput input,
      {DonationCampaign? original});
}
