import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:omniserv_mobile/core/security/secure_store.dart';
import 'package:omniserv_mobile/core/db/local_db.dart';

/// Base local cifrada del teléfono (M2.1).
///
/// - SQLCipher (lo empaqueta `package:sqlite3` por hooks, ver `pubspec.yaml`).
/// - La clave son 32 bytes aleatorios generados en el teléfono y guardados SOLO en
///   el almacén seguro (Keystore / Keychain); nunca sale del dispositivo ni del almacén.
/// - Falla cerrado: si la librería cargada no es SQLCipher, la base no se abre (no
///   se escribe nada en claro).
/// - Si la clave se perdió (almacén seguro borrado), el archivo es ilegible: se
///   descarta y se crea uno nuevo (los datos se vuelven a descargar del servidor).
class EncryptedDb {
  EncryptedDb({KeyValueStore? store, Future<Directory> Function()? dir})
      : _store = store ?? SecureKeyValueStore(),
        _dir = dir ?? getApplicationSupportDirectory;

  static const _kDbKey = 'local_db_key';
  static const fileName = 'omniserv_local.db';

  final KeyValueStore _store;
  final Future<Directory> Function() _dir;
  LocalDb? _db;

  Future<File> _file() async => File('${(await _dir()).path}${Platform.pathSeparator}$fileName');

  /// Base abierta (la abre la primera vez).
  Future<LocalDb> get db async => _db ??= await _open();

  Future<String> _key() async {
    final existing = await _store.read(_kDbKey);
    if (existing != null && RegExp(r'^[0-9a-f]{64}$').hasMatch(existing)) return existing;
    final r = Random.secure();
    final key = List.generate(32, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    await _store.write(_kDbKey, key);
    return key;
  }

  Future<LocalDb> _open() async {
    final file = await _file();
    await file.parent.create(recursive: true);
    final key = await _key();
    if (await file.exists() && !_canOpen(file, key)) {
      // Clave perdida o archivo dañado: no hay forma de leerlo, se empieza de cero.
      await _deleteFiles(file);
    }
    final db = LocalDb(NativeDatabase(file, setup: (raw) => applyKey(raw, key)));
    // Forzar la apertura ahora para que un error de cifrado salga aquí y no más tarde.
    await db.customSelect('SELECT count(*) FROM sqlite_master').get();
    return db;
  }

  /// Aplica la clave y verifica que el cifrado esté realmente activo.
  static void applyKey(Database raw, String hexKey) {
    final rows = raw.select('PRAGMA cipher_version');
    if (rows.isEmpty || (rows.first.values.first?.toString() ?? '').isEmpty) {
      throw StateError('SQLCipher no está disponible: la base local no se abre sin cifrado.');
    }
    // Clave binaria cruda (sin derivación: ya es aleatoria de 256 bits).
    raw.execute("PRAGMA key = \"x'$hexKey'\"");
    raw.execute('PRAGMA foreign_keys = ON');
    // La sync en segundo plano (M2.5) puede abrir la misma base desde otro isolate.
    raw.execute('PRAGMA busy_timeout = 5000');
    // Borrar de verdad el contenido eliminado (no dejar restos en páginas libres).
    raw.execute('PRAGMA secure_delete = ON');
  }

  static bool _canOpen(File file, String hexKey) {
    try {
      final raw = sqlite3.open(file.path);
      try {
        applyKey(raw, hexKey);
        raw.select('SELECT count(*) FROM sqlite_master');
        return true;
      } finally {
        raw.close();
      }
    } on SqliteException {
      return false;
    }
  }

  static Future<void> _deleteFiles(File file) async {
    for (final suffix in ['', '-wal', '-shm', '-journal']) {
      final f = File('${file.path}$suffix');
      if (await f.exists()) await f.delete();
    }
  }

  /// Borrado remoto / desvinculación (M1.8): cierra, borra el archivo y la clave.
  Future<void> wipe() async {
    await _db?.close();
    _db = null;
    await _deleteFiles(await _file());
    await _store.delete(_kDbKey);
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}

final encryptedDb = EncryptedDb();
