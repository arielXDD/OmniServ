import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:omniserv_mobile/core/db/encrypted_db.dart';
import 'package:omniserv_mobile/shared/models/models.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/modules/owner/offline_service.dart';
import 'package:omniserv_mobile/core/security/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory dir;
  late EncryptedDb edb;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('omni_off_');
    edb = EncryptedDb(store: MemoryKeyValueStore(), dir: () async => dir);
  });
  tearDown(() async {
    await edb.close();
    try {
      await dir.delete(recursive: true);
    } catch (_) {}
  });

  test('migra la cola vieja de SharedPreferences al outbox cifrado y borra las claves en claro', () async {
    SharedPreferences.setMockInitialValues({
      'omni_offline_sales_queue': jsonEncode([
        {
          'local_id': 'off_1',
          'payload': {
            'shift_id': 's1',
            'lines': [
              {'catalog_item_id': 'i1', 'quantity': 2}
            ],
            'pay_method': 'cash',
          },
          'total': 50,
          'pay_method': 'cash',
          'items_count': 2,
        }
      ]),
      'omni_offline_customers': jsonEncode([
        {'id': 'c1', 'full_name': 'Cliente', 'phone': '5551112222', 'email': 'c@x.com'}
      ]),
      'omni_offline_catalog': '[]',
      'omni_offline_shift': '{}',
    });
    final off = OfflineService(db: edb);
    final q = await off.getQueue();
    expect(q, hasLength(1));
    expect(q.single.localId, 'off_1');
    expect(q.single.payload['items'], [
      {'item_id': 'i1', 'quantity': 2.0, 'discount_pct': 0.0}
    ]);
    expect(q.single.total, 50);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().where((k) => k.startsWith('omni_offline_')), isEmpty);
  });

  test('la caché de clientes queda en la base cifrada, no en SharedPreferences', () async {
    SharedPreferences.setMockInitialValues({});
    final off = OfflineService(db: edb);
    await off.cacheCustomers([Customer.fromJson({'id': 'c1', 'full_name': 'PII-CLIENTE-ZZ', 'phone': '5551112222'})]);
    expect((await off.getCachedCustomers()).single.fullName, 'PII-CLIENTE-ZZ');
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    await edb.close();
    final bytes = await File('${dir.path}${Platform.pathSeparator}${EncryptedDb.fileName}').readAsBytes();
    expect(String.fromCharCodes(bytes).contains('PII-CLIENTE-ZZ'), isFalse);
    await OfflineService(db: edb).clearCaches();
    expect(await OfflineService(db: edb).getCachedCustomers(), isEmpty);
  });

  test('syncQueue: aplicada, rechazada por validación y sin red', () async {
    SharedPreferences.setMockInitialValues({});
    final off = OfflineService(db: edb);
    for (final id in ['a', 'b', 'c']) {
      await off.enqueueSale(payload: {'event_id': id, 'items': [], 'payments': []}, total: 0, payMethod: 'cash', itemsCount: 0);
    }
    final client = ApiClient(
      client: MockClient((req) async {
        final id = jsonDecode(req.body)['event_id'];
        if (id == 'a') return http.Response('{"ticket_number":1}', 201);
        if (id == 'b') return http.Response('{"message":"turno inválido"}', 400);
        throw http.ClientException('sin red');
      }),
      store: MemoryKeyValueStore(),
    );
    await client.init();
    expect(await off.syncQueue(client), 1);
    final pending = await off.getQueue();
    expect(pending.single.localId, 'c', reason: 'la rechazada sale de la cola; sin red queda pendiente');
  });
}
