abstract final class ApiEndpoints {
  static const login = '/auth/login';
  static const refresh = '/auth/refresh';
  static const logout = '/auth/logout';
  static const account = '/users/me';
  static const clans = '/clans';
  static const trees = '/family-trees';

  static String clan(int id) => '$clans/$id';
  static String events(int clanId) => '${clan(clanId)}/events';
}
