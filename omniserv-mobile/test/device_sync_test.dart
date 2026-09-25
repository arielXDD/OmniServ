import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:omniserv_mobile/core/db/local_db.dart';
import 'package:omniserv_mobile/core/sync/device_sync.dart';
import 'package:omniserv_mobile/core/sync/outbox.dart';
import 'package:omniserv_mobile/core/models/device_session.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/core/security/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response res(int status, Object body) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

Future<ApiClient> deviceClient(Future<http.Response> Function(http.Request) handler) async {
  SharedPreferences.setMockInitialValues({});
  final c = ApiClient(client: MockClient(handler), store: MemoryKeyValueStore());
  await c.init();
  await c.saveDeviceSession(DeviceSession(
    deviceId: 'dev-1',
    tenantId: 'ten-1',
    tenantName: 'Demo',
    accessToken: 'acc',
    refreshToken: 'ref',
    license: 'lic',
    modules: const ['pos', 'inventory'],
  ));
  return c;
}

Map<String, dynamic> fullPull() => {
      'cursor': '2026-09-25T10:00:00Z',
      'full': true,
      'modules': ['pos', 'inventory'],
      'employees': {
        'upserts': [
          {'id': 'e1', 'full_name': 'Ana', 'role': 'cajero', 'pin_hash': r'$2a$10$x'},
          {'id': 'e2', 'full_name': 'Beto', 'role': 'admin', 'pin_hash': r'$2a$10$y'},
        ],
        'deletes': [],
      },
      'catalog': {
        'upserts': [
          {'id': 'i1', 'name': 'Shampoo', 'base_price': 120, 'tax_rate_pct': 16, 'stock': 5, 'min_stock': 2, 'catalog_version': 3},
          {'id': 'i2', 'name': 'Tinte', 'base_price': 300.5, 'barcode': '750100', 'catalog_version': 4},
        ],
        'deletes': [],
      },
    };

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late LocalDb db;
  setUp(() => db = LocalDb(NativeDatabase.memory()));
  tearDown(() => db.close());

  group('outbox', () {
    test('el cuerpo del lote es JSON válido y el hash corresponde a los bytes del payload', () async {
      final o = Outbox(db);
      await o.enqueue(type: 'sale.create', payload: {'total': 10.5, 'nota': 'ñandú "comillas"'}, actorId: 'e1');
      final ev = (await db.pendingOutbox()).single;
      final body = jsonDecode(Outbox.batchBody([ev])) as Map<String, dynamic>;
      final e = (body['events'] as List).single as Map<String, dynamic>;
      expect(e['event_id'], ev.eventId);
      expect(e['actor_id'], 'e1');
      expect(e['payload_hash'], sha256.convert(utf8.encode(ev.payload)).toString());
      // El payload viaja literal: el texto dentro del cuerpo es exactamente el guardado.
      expect(Outbox.batchBody([ev]), contains('"payload":${ev.payload}}'));
    });

    test('event_id es un UUIDv7 distinto por evento', () async {
      final o = Outbox(db);
      final a = await o.enqueue(type: 'x', payload: {}, actorId: 'e1');
      final b = await o.enqueue(type: 'x', payload: {}, actorId: 'e1');
      expect(a, isNot(b));
      expect(a[14], '7', reason: 'versión 7');
    });

    test('solo se envían los eventos del canal pedido', () async {
      final o = Outbox(db);
      await o.enqueue(type: 'sale.create', payload: {}, actorId: '', channel: 'user');
      await o.enqueue(type: 'sale.create', payload: {}, actorId: 'e1');
      expect((await db.pendingOutbox()).single.channel, 'device');
      expect((await db.pendingOutbox(channel: 'user')).single.channel, 'user');
    });
  });

  group('sync del dispositivo', () {
    test('pull completo llena empleados y catálogo; el incremental aplica cambios y bajas', () async {
      final paths = <String>[];
      var call = 0;
      final c = await deviceClient((req) async {
        paths.add(req.url.toString());
        call++;
        if (call == 1) return res(200, fullPull());
        return res(200, {
          'cursor': '2026-09-25T11:00:00Z',
          'full': false,
          'employees': {
            'upserts': [],
            'deletes': ['e2'],
          },
          'catalog': {
            'upserts': [
              {'id': 'i1', 'name': 'Shampoo', 'base_price': 130, 'stock': 3, 'catalog_version': 5},
            ],
            'deletes': ['i2'],
          },
        });
      });
      final sync = DeviceSync(api: c, db: db);
      await sync.pull();
      expect(await db.catalogCount(), 2);
      expect((await db.employeesWithPin()).map((e) => e.fullName), ['Ana', 'Beto']);
      expect(await db.getMeta(DeviceSync.kCursor), '2026-09-25T10:00:00Z');

      await sync.pull();
      expect(paths.last, endsWith('/device/sync/pull?since=2026-09-25T10%3A00%3A00Z'));
      final items = await db.searchCatalog('');
      expect(items.single.id, 'i1');
      expect(items.single.basePrice, 130);
      expect(items.single.stock, 3);
      expect((await db.employeesWithPin()).single.id, 'e1');
      expect(await db.getMeta(DeviceSync.kCursor), '2026-09-25T11:00:00Z');
    });

    test('si la licencia pierde inventario y POS, el catálogo local se borra', () async {
      var call = 0;
      final c = await deviceClient((_) async {
        call++;
        if (call == 1) return res(200, fullPull());
        return res(200, {
          'cursor': 'c2',
          'full': false,
          'employees': {'upserts': [], 'deletes': []},
        });
      });
      final sync = DeviceSync(api: c, db: db);
      await sync.pull();
      await sync.pull();
      expect(await db.catalogCount(), 0);
    });

    test('push: aplicados y rechazados se marcan; sin red quedan pendientes', () async {
      var online = true;
      String? sentBody;
      final c = await deviceClient((req) async {
        if (req.url.path.endsWith('/device/sync/batch')) {
          if (!online) throw http.ClientException('sin red');
          sentBody = req.body;
          final events = (jsonDecode(req.body)['events'] as List).cast<Map<String, dynamic>>();
          return res(200, {
            'applied': events.length - 1,
            'rejected': 1,
            'rejected_items': [
              {'event_id': events.last['event_id'], 'reason': 'el rol del empleado no permite esta acción'},
            ],
          });
        }
        return res(200, fullPull());
      });
      final sync = DeviceSync(api: c, db: db);
      await sync.outbox.enqueue(type: 'sale.create', payload: {'n': 1}, actorId: 'e1');
      await sync.outbox.enqueue(type: 'customer.upsert', payload: {'n': 2}, actorId: 'e1');

      online = false;
      final r1 = await sync.run(renewLicense: false);
      expect(r1.ok, isFalse);
      expect(await db.pendingOutboxCount(), 2);
      expect((await db.pendingOutbox()).first.attempts, 1);

      online = true;
      final r2 = await sync.run(renewLicense: false);
      expect(r2.ok, isTrue);
      expect(r2.applied, 1);
      expect(r2.rejected, 1);
      expect(await db.pendingOutboxCount(), 0);
      final rejected = await sync.outbox.rejected();
      expect(rejected.single.lastError, contains('rol'));
      expect(jsonDecode(sentBody!)['events'], hasLength(2));
      expect(await sync.lastSyncAt(), isNotNull);
    });

    test('dispositivo desvinculado durante el push: se propaga para borrar todo', () async {
      final c = await deviceClient((req) async => res(401, {'wipe': true, 'message': 'desvinculado'}));
      final sync = DeviceSync(api: c, db: db);
      await sync.outbox.enqueue(type: 'sale.create', payload: {}, actorId: 'e1');
      await expectLater(sync.run(renewLicense: false), throwsA(isA<DeviceRevokedException>()));
    });

    test('dos sync simultáneas se unen en una sola', () async {
      var pulls = 0;
      final c = await deviceClient((req) async {
        pulls++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return res(200, fullPull());
      });
      final sync = DeviceSync(api: c, db: db);
      await Future.wait([sync.run(renewLicense: false), sync.run(renewLicense: false)]);
      expect(pulls, 1);
    });
  });
}
