import '../api_client/api_client.dart';
import '../api_client/api_error.dart';
import '../domain/models.dart';
import '../domain/repositories.dart';

Map<String, dynamic> _object(dynamic value) => value as Map<String, dynamic>;
Account _account(Map<String, dynamic> j) => Account(
  id: j['id'] as int, email: j['email'] as String, fullName: j['fullName'] as String,
  emailVerified: j['emailVerified'] as bool, phoneVerified: j['phoneVerified'] as bool,
);
Clan _clan(Map<String, dynamic> j) => Clan(id: j['id'] as int,
  name: j['name'] as String, description: j['description'] as String?);
PageData<T> _page<T>(dynamic data, T Function(Map<String, dynamic>) decode) {
  final j = _object(data);
  return PageData((j['content'] as List).map((e) => decode(_object(e))).toList(),
    last: j['last'] as bool);
}

class RestAuthRepository implements AuthRepository {
  RestAuthRepository(this.api);
  final ApiClient api;

  @override
  Future<Account?> restore() async {
    if (!await api.loadSession()) return null;
    try {
      return _account(_object(await api.get('/users/me')));
    } on ApiError catch (e) {
      if (e.status == 401) {
        await api.clearSession();
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<Account> login(String email, String password) async {
    final data = _object(await api.publicPost('/auth/login',
      {'email': email.trim(), 'password': password}));
    final account = _account(_object(data['user']));
    await api.setSession(TokenPair.fromJson(data));
    return account;
  }

  @override
  Future<void> logout() => api.logout();
}

class RestWorkspaceRepository implements WorkspaceRepository {
  RestWorkspaceRepository(this.api);
  final ApiClient api;
  Map<String, dynamic> _query(int page) => {'page': page, 'size': 20};

  @override
  Future<PageData<Clan>> clans(int page) async =>
    _page(await api.get('/clans', query: _query(page)), _clan);

  @override
  Future<Clan> clan(int id) async {
    final result = _clan(_object(await api.get('/clans/$id')));
    if (result.id != id) throw const FormatException('Clan mismatch');
    return result;
  }

  @override
  Future<PageData<FamilyTree>> trees(int clanId, int page) async {
    final result = _page(await api.get('/family-trees',
      query: {..._query(page), 'clanId': clanId}), (j) => FamilyTree(
        id: j['id'] as int, clanId: j['clanId'] as int, name: j['name'] as String,
        description: j['description'] as String?));
    if (result.items.any((t) => t.clanId != clanId)) {
      throw const FormatException('Tree scope mismatch');
    }
    return result;
  }

  @override
  Future<PageData<ClanEvent>> events(int clanId, int page) async {
    final result = _page(await api.get('/clans/$clanId/events', query: _query(page)),
      (j) => ClanEvent(id: j['id'] as int, clanId: j['clanId'] as int,
        name: j['name'] as String, status: j['status'] as String,
        startTime: j['startTime'] as String?));
    if (result.items.any((e) => e.clanId != clanId)) {
      throw const FormatException('Event scope mismatch');
    }
    return result;
  }
}
