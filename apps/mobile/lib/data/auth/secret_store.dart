import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/ids.dart';

/// Almacén de secretos del dispositivo (Android Keystore vía flutter_secure_storage).
/// Guarda tokens, id de instalación, hash del PIN y la clave de la base local.
abstract class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SecureSecretStore implements SecretStore {
  SecureSecretStore([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Implementación en memoria para pruebas.
class MemorySecretStore implements SecretStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

abstract final class SecretKeys {
  static const accessToken = 'access_token';
  static const refreshToken = 'refresh_token';
  static const installId = 'install_id';
  static const pinHash = 'pin_hash';
  static const databaseKey = 'database_key';
}

/// Id estable de esta instalación de la app (se regenera solo si se reinstala: escenario E12).
Future<String> installIdOf(SecretStore store) async {
  final existing = await store.read(SecretKeys.installId);
  if (existing != null) return existing;
  final created = newId();
  await store.write(SecretKeys.installId, created);
  return created;
}
