import '../../api_client/api_client.dart';
import '../../api_client/api_endpoints.dart';
import '../../domain/failure.dart';
import '../../domain/models/donation.dart';
import '../../domain/models/donation_notice.dart';
import '../../domain/models/page_data.dart';
import '../../domain/repositories/donation_notice_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/donation_mapper.dart';
import '../mappers/json_reader.dart';

class RestDonationNoticeRepository implements DonationNoticeRepository {
  RestDonationNoticeRepository(this.api) : _epoch = api.sessionEpoch;
  final ApiClient api;
  final int _epoch;

  @override
  bool get sessionActive => api.sessionEpoch == _epoch;

  Future<dynamic> _get(String path, {Map<String, dynamic>? query}) async {
    api.requireSessionEpoch(_epoch);
    final value = await api.get(path, query: query);
    api.requireSessionEpoch(_epoch);
    return value;
  }

  @override
  Future<PageData<DonationNotice>> inbox(int page) async => decodePage(
        await _get(ApiEndpoints.donationNotices, query: pageQuery(page)),
        _decodeNotice,
      );

  DonationNotice _decodeNotice(Map<String, dynamic> j) {
    int? target(String key) => j[key] == null ? null : positiveId(j, key);
    final notice = DonationNotice(
          id: positiveId(j, 'id'),
          donationId: target('donationId'),
          clanId: target('clanId'),
          campaignId: target('campaignId'),
          refundRequestId: target('refundRequestId'),
          issueId: target('issueId'),
          kind: requiredField<String>(j, 'kind'),
          title: requiredField<String>(j, 'title'),
          status: requiredField<String>(j, 'status'),
          createdAt: requiredField<String>(j, 'createdAt'),
    );
    if (notice.campaignOpened
        ? notice.campaignId == null || notice.clanId == null ||
            notice.donationId != null || notice.refundRequestId != null ||
            notice.issueId != null
        : notice.donationId == null || notice.campaignId != null) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    return notice;
  }

  @override
  Future<int> unreadCount() async {
    final value = await _get(ApiEndpoints.donationUnread);
    if (value is! int || value < 0) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    return value;
  }

  @override
  Future<void> markRead(int id) async {
    api.requireSessionEpoch(_epoch);
    await api.postEmpty(ApiEndpoints.donationNoticeRead(id));
    api.requireSessionEpoch(_epoch);
  }

  @override
  Future<Donation> resolve(int donationId) async {
    // The BE detail endpoint enforces donor/current owner visibility.
    final item = decodeDonation(
        jsonObject(await _get(ApiEndpoints.donation(donationId))));
    if (item.id != donationId) {
      throw const AppFailure(AppStrings.scopeMismatch);
    }
    return item;
  }
}
