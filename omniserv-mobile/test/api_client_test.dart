import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:omniserv_mobile/core/models/device_session.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/core/security/secure_store.dart';

Map<String, dynamic> sessionJson({String access = 'acc-1', String refresh = 'ref-1'}) => {
      'device_id': 'dev-1',
      'tenant_id': 'ten-1',
      'tenant_name': 'Demo',
      'access_token': access,
      'refresh_token': refresh,
      'license': 'lic',
      'modules': ['inventory', 'pos'],
    };

http.Response json(int status, Object body) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'omniserv_token': 'token-viejo-en-claro'}));

  test('init borra el token viejo en texto plano de SharedPreferences', () async {
    final store = MemoryKeyValueStore();
    final c = ApiClient(client: MockClient((_) async => json(200, {})), store: store);
    await c.init();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('omniserv_token'), isNull);
    expect(c.hasToken, isFalse);
  });

  test('los tokens de usuario se guardan en el almacén seguro, no en SharedPreferences', () async {
    final store = MemoryKeyValueStore();
    final c = ApiClient(client: MockClient((_) async => json(200, {})), store: store);
    await c.init();
    await c.saveToken('acc', refreshToken: 'ref');
    expect(store.values['user_access_token'], 'acc');
    expect(store.values['user_refresh_token'], 'ref');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().any((k) => (prefs.get(k) ?? '').toString().contains('acc')), isFalse);
    await c.clearToken();
    expect(store.values, isEmpty);
  });

  test('redeem guarda la sesión del dispositivo y se recupera al reiniciar', () async {
    final store = MemoryKeyValueStore();
    late http.Request sent;
    final c = ApiClient(
      client: MockClient((req) async {
        sent = req;
        return json(201, sessionJson());
      }),
      store: store,
    );
    await c.init();
    final s = await c.redeem('OMNI-7KQ4-XM2P-9RTA', {'name': 'Caja'});
    expect(sent.url.path, endsWith('/activation/redeem'));
    expect(sent.headers['Authorization'], isNull);
    expect(s.modules, ['inventory', 'pos']);

    final c2 = ApiClient(client: MockClient((_) async => json(200, {})), store: store);
    await c2.init();
    expect(c2.isActivatedDevice, isTrue);
    expect(c2.device!.deviceId, 'dev-1');
  });

  test('en /device/* se usa el token del dispositivo; en el resto, el del usuario', () async {
    final store = MemoryKeyValueStore();
    final auth = <String, String?>{};
    final c = ApiClient(
      client: MockClient((req) async {
        auth[req.url.path] = req.headers['Authorization'];
        return json(200, {});
      }),
      store: store,
    );
    await c.init();
    await c.saveToken('user-acc');
    await c.saveDeviceSession(DeviceSession.fromResponse(sessionJson()));
    await c.get('/device/me');
    await c.get('/users');
    expect(auth['/api/v1/device/me'], 'Bearer acc-1');
    expect(auth['/api/v1/users'], 'Bearer user-acc');
  });

  test('401 en /device/* renueva la sesión y reintenta una vez', () async {
    final store = MemoryKeyValueStore();
    var calls = 0;
    final c = ApiClient(
      client: MockClient((req) async {
        if (req.url.path.endsWith('/activation/refresh')) {
          expect(jsonDecode(req.body)['refresh_token'], 'ref-1');
          return json(200, sessionJson(access: 'acc-2', refresh: 'ref-2'));
        }
        calls++;
        if (req.headers['Authorization'] == 'Bearer acc-1') return json(401, {'message': 'token inválido o expirado'});
        return json(200, {'ok': true});
      }),
      store: store,
    );
    await c.init();
    await c.saveDeviceSession(DeviceSession.fromResponse(sessionJson()));
    final res = await c.get('/device/me');
    expect(res['ok'], isTrue);
    expect(calls, 2);
    expect(c.device!.refreshToken, 'ref-2');
    expect(DeviceSession.decode(store.values['device_session'])!.accessToken, 'acc-2');
  });

  test('"wipe": true borra la sesión del dispositivo y avisa (borrado remoto)', () async {
    final store = MemoryKeyValueStore();
    var revoked = false;
    final c = ApiClient(
      client: MockClient((_) async => json(401, {'message': 'desvinculado', 'wipe': true})),
      store: store,
    )..onDeviceRevoked = () => revoked = true;
    await c.init();
    await c.saveDeviceSession(DeviceSession.fromResponse(sessionJson()));
    await expectLater(c.get('/device/me'), throwsA(isA<DeviceRevokedException>()));
    expect(revoked, isTrue);
    expect(c.isActivatedDevice, isFalse);
    expect(store.values.containsKey('device_session'), isFalse);
  });

  test('refresh de dispositivo rechazado (token copiado) termina la sesión', () async {
    final store = MemoryKeyValueStore();
    var revoked = false;
    final c = ApiClient(
      client: MockClient((req) async {
        if (req.url.path.endsWith('/activation/refresh')) {
          return json(401, {'message': 'sesión de dispositivo inválida'});
        }
        return json(401, {'message': 'token inválido o expirado'});
      }),
      store: store,
    )..onDeviceRevoked = () => revoked = true;
    await c.init();
    await c.saveDeviceSession(DeviceSession.fromResponse(sessionJson()));
    await expectLater(c.get('/device/me'), throwsA(isA<DeviceRevokedException>()));
    expect(revoked, isTrue);
    expect(c.isActivatedDevice, isFalse);
  });

  test('401 de usuario usa el refresh token del body y reintenta', () async {
    final store = MemoryKeyValueStore();
    final c = ApiClient(
      client: MockClient((req) async {
        if (req.url.path.endsWith('/auth/refresh')) {
          expect(jsonDecode(req.body)['refresh_token'], 'uref-1');
          return json(200, {'access_token': 'uacc-2', 'refresh_token': 'uref-2'});
        }
        if (req.headers['Authorization'] == 'Bearer uacc-1') return json(401, {'message': 'expirado'});
        return json(200, {'ok': true});
      }),
      store: store,
    );
    await c.init();
    await c.saveToken('uacc-1', refreshToken: 'uref-1');
    expect((await c.get('/auth/me'))['ok'], isTrue);
    expect(store.values['user_refresh_token'], 'uref-2');
  });

  test('si el refresh de usuario falla se borra la sesión y se propaga el 401', () async {
    final store = MemoryKeyValueStore();
    final c = ApiClient(
      client: MockClient((req) async => json(401, {'message': 'refresh token inválido'})),
      store: store,
    );
    await c.init();
    await c.saveToken('uacc-1', refreshToken: 'uref-1');
    await expectLater(c.get('/auth/me'), throwsA(isA<ApiException>()));
    expect(c.hasToken, isFalse);
    expect(store.values, isEmpty);
  });
}
