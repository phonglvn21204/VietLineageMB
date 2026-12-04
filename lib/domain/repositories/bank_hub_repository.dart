import '../models/bank_hub.dart';
import '../models/page_data.dart';

abstract interface class BankHubRepository {
  bool get sessionActive;
  Future<BankHubStatus> status();
  Future<PageData<BankHubAccount>> accounts(int page);
  Future<BankHostedLink> link(BankHubStatus status, BankLinkPurpose purpose,
      {int? accountId});
  Future<void> refresh(BankHubAccount account);
}
