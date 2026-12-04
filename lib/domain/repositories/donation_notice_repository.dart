import '../models/donation.dart';
import '../models/donation_notice.dart';
import '../models/page_data.dart';

abstract interface class DonationNoticeRepository {
  bool get sessionActive;
  Future<PageData<DonationNotice>> inbox(int page);
  Future<int> unreadCount();
  Future<void> markRead(int id);
  Future<Donation> resolve(int donationId);
}
