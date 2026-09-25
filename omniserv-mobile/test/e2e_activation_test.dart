// Prueba de contrato contra la API local real (no simulada).
// Requiere la API corriendo en http://localhost:8080 con los datos demo.
//
//   OMNISERV_E2E=1 flutter test test/e2e_activation_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:omniserv_mobile/core/models/device_session.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/core/license/license.dart';
import 'package:omniserv_mobile/core/security/secure_store.dart';

void main() {
  final enabled = Platform.environment['OMNISERV_E2E'] == '1';

  test('dueño genera código → el teléfono lo canjea → usa /device/* → renueva sesión', () async {
    SharedPreferences.setMockInitialValues({});
    final ownerStore = MemoryKeyValueStore();
    final owner = ApiClient(client: http.Client(), store: ownerStore);
    await owner.init();

    // Login del dueño con audiencia mobile: el refresh token llega en el body (F2.2).
    final login = await owner.post('/auth/login', {
      'email': 'admin@demo.com',
      'password': 'OmniServ2026!',
      'audience': 'mobile',
    }) as Map<String, dynamic>;
    expect(login['refresh_token'], isNotNull, reason: 'el login mobile debe devolver refresh_token');
    await owner.saveToken(login['access_token'] as String, refreshToken: login['refresh_token'] as String);

    final created = await owner.post('/activation/codes', {'template': 'e2e-movil', 'max_devices': 1})
        as Map<String, dynamic>;
    final code = created['code'] as String;

    // Teléfono nuevo (otro almacén): canje.
    final phoneStore = MemoryKeyValueStore();
    final phone = ApiClient(client: http.Client(), store: phoneStore);
    await phone.init();
    final session = await phone.redeem(code.toLowerCase(), {'name': 'E2E Flutter', 'model': 'test'});
    expect(session.modules, isNotEmpty);
    expect(phoneStore.values['device_session'], isNotNull);

    final me = await phone.get('/device/me') as Map<String, dynamic>;
    expect(me['device_id'], session.deviceId);

    // M1.7: la licencia que firma la API real se verifica con la clave embebida en la app.
    final lic = verifyLicense(
      session.license,
      expectedDeviceId: session.deviceId,
      expectedTenantId: session.tenantId,
      now: DateTime.now().toUtc(),
    );
    expect(lic.status, LicenseStatus.active, reason: lic.reason);
    expect(lic.modules..sort(), [...session.modules]..sort());
    // La misma licencia no sirve para otro dispositivo.
    expect(
      verifyLicense(session.license,
              expectedDeviceId: 'otro', expectedTenantId: session.tenantId, now: DateTime.now().toUtc())
          .status,
      LicenseStatus.invalid,
    );

    // M1.6: catálogo para operar sin conexión.
    final cat = await phone.get('/device/catalog') as Map<String, dynamic>;
    expect(cat['count'], greaterThan(0));
    expect((cat['items'] as List).first, contains('base_price'));
    expect((cat['items'] as List).first.containsKey('cost_price'), isFalse, reason: 'sin costos');

    // El token del teléfono no sirve en rutas de negocio.
    await phone.saveToken(session.accessToken);
    await expectLater(phone.get('/users'), throwsA(isA<ApiException>()));
    await phone.clearToken();

    // Access token vencido/alterado → el cliente renueva solo y reintenta.
    await phone.saveDeviceSession(DeviceSession(
      deviceId: session.deviceId,
      tenantId: session.tenantId,
      tenantName: session.tenantName,
      accessToken: 'token-invalido',
      refreshToken: session.refreshToken,
      license: session.license,
      modules: session.modules,
    ));
    final me2 = await phone.get('/device/me') as Map<String, dynamic>;
    expect(me2['device_id'], session.deviceId);
    expect(phone.device!.refreshToken, isNot(session.refreshToken), reason: 'el refresh rota');

    // M1.8: el dueño desvincula el teléfono → la app recibe "wipe" y borra su sesión.
    var wiped = false;
    phone.onDeviceRevoked = () => wiped = true;
    await owner.post('/auth/devices/${session.deviceId}/revoke', {'reason': 'prueba e2e'});
    await expectLater(phone.get('/device/me'), throwsA(isA<DeviceRevokedException>()));
    expect(wiped, isTrue);
    expect(phone.isActivatedDevice, isFalse);
    expect(phoneStore.values.containsKey('device_session'), isFalse);

    // El código era de un solo dispositivo: un segundo canje falla.
    final other = ApiClient(client: http.Client(), store: MemoryKeyValueStore());
    await other.init();
    await expectLater(other.redeem(code, {'name': 'otro'}), throwsA(isA<ApiException>()));
  }, skip: enabled ? false : 'OMNISERV_E2E=1 para correr contra la API local');
}
