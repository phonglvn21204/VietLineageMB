abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const clans = '/clans';
  static const clanChild = ':id';
  static const clanIdParam = 'id';

  static String workspace(int clanId) => '$clans/$clanId';
}
