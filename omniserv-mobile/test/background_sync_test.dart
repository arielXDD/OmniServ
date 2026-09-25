import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:omniserv_mobile/core/db/encrypted_db.dart';
import 'package:omniserv_mobile/core/sync/background_sync.dart';
import 'package:omniserv_mobile/core/models/device_session.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/core/license/license_service.dart';
import 'package:omniserv_mobile/core/security/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory dir;
  late MemoryKeyValueStore dbStore;
  final lic = LicenseService(store: MemoryKeyValueStore());

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dir = await Directory.systemTemp.createTemp('omni_bg_');
    dbStore = MemoryKeyValueStore();
  });
  tearDown(() async {
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  });

  Future<ApiClient> client(Future<http.Response> Function(http.Request) h, {bool activated = true}) async {
    final store = MemoryKeyValueStore();
    if (activated) {
      store.values['device_session'] = DeviceSession(
        deviceId: 'd', tenantId: 't', tenantName: 'Demo', accessToken: 'a', refreshToken: 'r',
        license: 'l', modules: const ['pos'],
      ).encode();
    }
    return ApiClient(client: MockClient(h), store: store);
  }

  EncryptedDb edb() => EncryptedDb(store: dbStore, dir: () async => dir);

  test('sin teléfono activado no hace nada y termina bien', () async {
    var calls = 0;
    final c = await client((_) async {
      calls++;
      return http.Response('{}', 200);
    }, activated: false);
    expect(await BackgroundSync.runOnce(client: c, db: edb(), license: lic), isTrue);
    expect(calls, 0);
  });

  test('sin red: devuelve false para que el sistema reintente, y la base queda cerrada', () async {
    final c = await client((_) async => throw http.ClientException('sin red'));
    final e = edb();
    expect(await BackgroundSync.runOnce(client: c, db: e, license: lic), isFalse);
    expect(await dir.list().isEmpty, isFalse, reason: 'la base se creó');
  });

  test('desvinculado: borrado remoto también en segundo plano', () async {
    final c = await client((_) async => http.Response(jsonEncode({'wipe': true}), 401));
    final e = edb();
    await (await e.db).setMeta('x', 'y');
    await e.close();
    expect(await BackgroundSync.runOnce(client: c, db: e, license: lic), isTrue);
    expect(File('${dir.path}${Platform.pathSeparator}${EncryptedDb.fileName}').existsSync(), isFalse);
    expect(dbStore.values.containsKey('local_db_key'), isFalse);
  });
}
