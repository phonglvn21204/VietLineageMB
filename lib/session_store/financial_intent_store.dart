import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persist only an opaque fingerprint and a random key; never a transfer body.
abstract interface class FinancialIntentStore {
  Future<String?> read(String slot);
  Future<void> write(String slot, String value);
  Future<void> clear(String slot);
}

class SecureFinancialIntentStore implements FinancialIntentStore {
  const SecureFinancialIntentStore();
  static const _storage = FlutterSecureStorage();
  String _key(String slot) => 'vietlineage.financial.v1.$slot';
  @override
  Future<String?> read(String slot) => _storage.read(key: _key(slot));
  @override
  Future<void> write(String slot, String value) =>
      _storage.write(key: _key(slot), value: value);
  @override
  Future<void> clear(String slot) => _storage.delete(key: _key(slot));
}

class FinancialIntentGuard {
  FinancialIntentGuard(this.store);
  final FinancialIntentStore store;
  final _running = <String>{};

  Future<T> send<T>({
    required String slot,
    required Map<String, dynamic> body,
    required void Function() requireSession,
    required Future<T> Function(String key) request,
    required bool Function(Object error) definitelyRejected,
  }) async {
    if (!_running.add(slot)) throw const FinancialIntentBlocked();
    try {
      requireSession();
      final hash = sha256.convert(utf8.encode(jsonEncode(body))).toString();
      final saved = await store.read(slot);
      requireSession();
      String key;
      if (saved == null) {
        final random = Random.secure();
        key = List.generate(24,
                (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'))
            .join();
        await store.write(slot, '$hash:$key');
      } else {
        final pieces = saved.split(':');
        if (pieces.length != 2 ||
            pieces.first != hash ||
            !RegExp(r'^[a-f0-9]{48}$').hasMatch(pieces.last)) {
          throw const FinancialIntentBlocked();
        }
        key = pieces.last;
      }
      requireSession();
      try {
        final result = await request(key);
        requireSession();
        // A storage deletion failure must not turn an acknowledged write into a new write.
        try {
          await store.clear(slot);
        } catch (_) {}
        return result;
      } catch (error) {
        if (definitelyRejected(error)) {
          requireSession();
          await store.clear(slot);
        }
        rethrow;
      }
    } finally {
      _running.remove(slot);
    }
  }
}

class FinancialIntentBlocked implements Exception {
  const FinancialIntentBlocked();
}
