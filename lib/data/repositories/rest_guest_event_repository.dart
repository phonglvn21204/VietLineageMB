import '../../api_client/api_client.dart';
import '../../api_client/api_error.dart';
import '../../domain/failure.dart';
import '../../domain/models/guest_event.dart';
import '../../domain/repositories/guest_event_repository.dart';
import '../../shared_ui/constants/app_strings.dart';
import '../mappers/event_feature_mapper.dart';
import '../mappers/json_reader.dart';

class RestGuestEventRepository implements GuestEventRepository {
  RestGuestEventRepository(this.api);
  final ApiClient api;

  void _validate(String slug) {
    if (!GuestWebsiteSlug.valid(slug)) {
      throw const AppFailure(AppStrings.invalidGuestLink);
    }
  }

  @override
  Future<List<GuestEvent>> events(String slug, {WebsiteGrant? grant}) async {
    _validate(slug);
    if (grant?.expired == true) throw const AppFailure(AppStrings.guestExpired);
    final Object? raw;
    try {
      raw = await api.guestEvents(slug, accessToken: grant?.token);
    } on ApiError catch (error) {
      if (const [401, 403, 404].contains(error.status)) {
        throw const GuestAccessDenied(AppStrings.guestDenied);
      }
      rethrow;
    }
    if (raw is! List) throw const AppFailure(AppStrings.invalidResponse);
    return List.unmodifiable(raw.map((item) {
      final json = jsonObject(item);
      final type = requiredField<String>(json, 'type');
      if (json['timeZone'] != 'Asia/Ho_Chi_Minh' ||
          !const ['MEMORIAL', 'CLAN_MEETING', 'CLAN_ACTIVITY', 'OTHER']
              .contains(type)) {
        throw const AppFailure(AppStrings.invalidResponse);
      }
      return GuestEvent(
          id: positiveId(json, 'id'),
          name: requiredField<String>(json, 'name'),
          type: type,
          description: optionalText(json, 'description'),
          startTime: wallClock(json, 'startTime'),
          endTime: wallClock(json, 'endTime'));
    }));
  }

  @override
  Future<WebsiteGrant> exchange(String slug, String code) async {
    _validate(slug);
    if (!RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(code.trim())) {
      throw const AppFailure(AppStrings.invalidGuestCode);
    }
    final Map<String, dynamic> json;
    try {
      json = jsonObject(await api.exchangeGuestCode(slug, code.trim()));
    } on ApiError catch (error) {
      if (const [400, 401, 403, 404].contains(error.status)) {
        throw const GuestAccessDenied(AppStrings.guestDenied);
      }
      rethrow;
    }
    final token = requiredField<String>(json, 'accessToken');
    final expires = DateTime.tryParse(requiredField<String>(json, 'expiresAt'));
    if (token.isEmpty || expires == null || !expires.isUtc) {
      throw const AppFailure(AppStrings.invalidResponse);
    }
    final grant = WebsiteGrant(token, expires);
    if (grant.expired) throw const AppFailure(AppStrings.guestExpired);
    return grant;
  }
}
