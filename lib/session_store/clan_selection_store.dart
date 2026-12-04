import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class ClanSelectionStore {
  Future<int?> read(int accountId);
  Future<void> write(int accountId, int clanId);
  Future<void> clear(int accountId);
}

class SecureClanSelectionStore implements ClanSelectionStore {
  const SecureClanSelectionStore([this.storage = const FlutterSecureStorage()]);
  final FlutterSecureStorage storage;

  String _key(int accountId) => 'vietlineage.clan.v1.$accountId';

  @override
  Future<int?> read(int accountId) async {
    final id = int.tryParse(await storage.read(key: _key(accountId)) ?? '');
    return id != null && id > 0 ? id : null;
  }

  @override
  Future<void> write(int accountId, int clanId) =>
      storage.write(key: _key(accountId), value: clanId.toString());

  @override
  Future<void> clear(int accountId) => storage.delete(key: _key(accountId));
}
