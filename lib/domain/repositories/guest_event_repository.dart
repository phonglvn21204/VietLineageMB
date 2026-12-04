import '../models/guest_event.dart';

abstract interface class GuestEventRepository {
  Future<List<GuestEvent>> events(String slug, {WebsiteGrant? grant});
  Future<WebsiteGrant> exchange(String slug, String code);
}
