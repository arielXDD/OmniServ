// Prueba de contrato del núcleo offline (M2) contra la API local real.
// Requiere la API en http://localhost:8080 con los datos demo y la migración 019.
//
//   OMNISERV_E2E=1 flutter test test/e2e_device_sync_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:omniserv_mobile/core/auth/employee_session.dart';
import 'package:omniserv_mobile/core/db/encrypted_db.dart';
import 'package:omniserv_mobile/core/sync/device_sync.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/core/security/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

void main() {
  final enabled = Platform.environment['OMNISERV_E2E'] == '1';

  test('activar → pull a la base cifrada → PIN offline → outbox → servidor', () async {
    SharedPreferences.setMockInitialValues({});
    final owner = ApiClient(client: http.Client(), store: MemoryKeyValueStore());
    await owner.init();
    final login = await owner.post('/auth/login', {
      'email': 'admin@demo.com',
      'password': 'OmniServ2026!',
      'audience': 'mobile',
    }) as Map<String, dynamic>;
    await owner.saveToken(login['access_token'] as String, refreshToken: login['refresh_token'] as String);

    // El dueño asigna el PIN a un empleado desde el panel.
    final users = (await owner.get('/users') as List).cast<Map<String, dynamic>>();
    final cajero = users.firstWhere((u) => u['role'] == 'cajero' && u['status'] == 'active');
    final setPin = await http.put(Uri.parse('${owner.baseUrl}/users/${cajero['id']}/pin'),
        headers: {'Authorization': 'Bearer ${owner.token}', 'Content-Type': 'application/json'},
        body: '{"pin":"4821"}');
    expect(setPin.statusCode, 200, reason: setPin.body);

    final code = (await owner.post('/activation/codes', {'template': 'e2e-m2-app', 'max_devices': 1}))['code'] as String;

    // Teléfono: canje y descarga a la base local CIFRADA.
    final phone = ApiClient(client: http.Client(), store: MemoryKeyValueStore());
    await phone.init();
    final session = await phone.redeem(code, {'name': 'E2E M2 Flutter'});
    final dir = await Directory.systemTemp.createTemp('omni_e2e_');
    final edb = EncryptedDb(store: MemoryKeyValueStore(), dir: () async => dir);
    final db = await edb.db;
    final sync = DeviceSync(api: phone, db: db);
    await sync.pull();
    expect(await db.catalogCount(), greaterThan(0));
    final emps = await db.employeesWithPin();
    expect(emps.map((e) => e.id), contains(cajero['id']));

    // PIN verificado sin red contra el hash del servidor.
    final es = EmployeeSession(db);
    expect((await es.unlock(cajero['id'] as String, '0000')).result, PinResult.wrong);
    expect((await es.unlock(cajero['id'] as String, '4821')).result, PinResult.ok);

    // Acción offline → outbox → servidor, firmada por el empleado.
    final customerId = const Uuid().v4();
    await sync.outbox.enqueue(
      type: 'customer.upsert',
      payload: {'id': customerId, 'full_name': 'Cliente desde el teléfono', 'phone': '5550002222'},
      actorId: es.current!.id,
    );
    final report = await sync.run(renewLicense: false);
    expect(report.ok, isTrue, reason: report.error);
    expect(report.applied, 1);
    expect(await db.pendingOutboxCount(), 0);
    final customers = (await owner.get('/customers') as List).cast<Map<String, dynamic>>();
    expect(customers.any((c) => c['id'] == customerId), isTrue);

    // Desvincular: el siguiente sync avisa para borrar todo.
    await owner.post('/auth/devices/${session.deviceId}/revoke', {'reason': 'e2e m2 app'});
    await expectLater(sync.run(renewLicense: false), throwsA(isA<DeviceRevokedException>()));
    es.lock();
    await edb.wipe();
    await dir.delete(recursive: true);
  }, skip: enabled ? false : 'Define OMNISERV_E2E=1 con la API local corriendo');
}
