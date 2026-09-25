import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:omniserv_mobile/core/db/encrypted_db.dart';
import 'package:omniserv_mobile/core/db/local_db.dart';
import 'package:omniserv_mobile/core/security/secure_store.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory dir;
  late MemoryKeyValueStore store;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('omni_db_');
    store = MemoryKeyValueStore();
  });
  tearDown(() async {
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  });

  EncryptedDb make() => EncryptedDb(store: store, dir: () async => dir);
  File dbFile() => File('${dir.path}${Platform.pathSeparator}${EncryptedDb.fileName}');

  Future<void> writeSecret(LocalDb db) => db.upsertCatalog([
        CatalogItemsCompanion.insert(id: 'i1', name: 'SECRETO-PRODUCTO-XYZ', basePrice: const Value(12.5)),
      ]);

  test('el archivo está cifrado: no es SQLite en claro ni contiene los datos', () async {
    final e = make();
    await writeSecret(await e.db);
    await e.close();

    final bytes = await dbFile().readAsBytes();
    expect(String.fromCharCodes(bytes.take(15)), isNot('SQLite format 3'));
    expect(String.fromCharCodes(bytes).contains('SECRETO-PRODUCTO-XYZ'), isFalse);
    // Sin clave, SQLite/SQLCipher no puede leerlo.
    final raw = sqlite3.open(dbFile().path);
    expect(() => raw.select('SELECT * FROM sqlite_master'), throwsA(isA<SqliteException>()));
    raw.close();
  });

  test('la clave vive en el almacén seguro y es de 256 bits', () async {
    final e = make();
    await e.db;
    expect(store.values['local_db_key'], matches(RegExp(r'^[0-9a-f]{64}$')));
    await e.close();
  });

  test('con la misma clave los datos persisten entre aperturas', () async {
    final e = make();
    await writeSecret(await e.db);
    await e.close();
    final again = make();
    expect((await (await again.db).searchCatalog('SECRETO')).single.basePrice, 12.5);
    await again.close();
  });

  test('con otra clave no se lee: se descarta el archivo y se empieza de cero', () async {
    final e = make();
    await writeSecret(await e.db);
    await e.close();
    store.values['local_db_key'] = 'ab' * 32; // almacén seguro restablecido
    final other = make();
    expect(await (await other.db).catalogCount(), 0);
    await other.close();
  });

  test('wipe borra el archivo y la clave', () async {
    final e = make();
    await writeSecret(await e.db);
    await e.wipe();
    expect(await dbFile().exists(), isFalse);
    expect(store.values.containsKey('local_db_key'), isFalse);
  });
}
