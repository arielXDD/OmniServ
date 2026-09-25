import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Almacén clave/valor para secretos (tokens, sesión del dispositivo, licencia).
///
/// En el teléfono usa el Keystore de Android / Keychain de iOS mediante
/// `flutter_secure_storage` (hallazgo H7, tarea F2.2). Antes el token se guardaba en
/// `SharedPreferences` en texto plano.
abstract class KeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SecureKeyValueStore implements KeyValueStore {
  SecureKeyValueStore([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              // iOS: solo accesible con el dispositivo desbloqueado y sin migrar a otro equipo.
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
            );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Implementación en memoria para tests.
class MemoryKeyValueStore implements KeyValueStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}
