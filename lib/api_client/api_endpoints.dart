abstract final class ApiEndpoints {
  static const login = '/auth/login';
  static const refresh = '/auth/refresh';
  static const logout = '/auth/logout';
  static const account = '/users/me';
  static const clans = '/clans';
  static const trees = '/family-trees';

  static String clan(int id) => '$clans/$id';
  static String events(int clanId) => '${clan(clanId)}/events';

  static String event(int clanId, int id) => '${events(clanId)}/$id';
  static String publishEvent(int clanId, int id) =>
      '${event(clanId, id)}/publish';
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
