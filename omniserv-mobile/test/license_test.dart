import 'dart:convert';
import 'dart:io';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omniserv_mobile/core/models/device_session.dart';
import 'package:omniserv_mobile/core/license/license.dart';
import 'package:omniserv_mobile/core/license/license_service.dart';
import 'package:omniserv_mobile/core/security/secure_store.dart';

final _priv = File('test/fixtures/test_license_private.pem').readAsStringSync();
final _pub = File('test/fixtures/test_license_public.pem').readAsStringSync();
final _attacker = File('test/fixtures/attacker_private.pem').readAsStringSync();

final _t0 = DateTime.utc(2026, 9, 25, 12);
int _s(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;

Map<String, dynamic> _claims({
  String did = 'dev-1',
  String tid = 'ten-1',
  String aud = licenseAudience,
  String iss = licenseIssuer,
  Duration ttl = const Duration(days: 14),
  DateTime? iat,
}) {
  final at = iat ?? _t0;
  return {
    'tid': tid,
    'tname': 'Demo',
    'did': did,
    'sub': did,
    'mods': ['inventory', 'pos'],
    'plan': 'pro',
    'iss': iss,
    'aud': [aud],
    'iat': _s(at),
    'exp': _s(at.add(ttl)),
  };
}

String _sign(Map<String, dynamic> claims, {String? key, String typ = 'license+jwt'}) =>
    JWT(claims, header: {'typ': typ, 'kid': 'omniserv-key-2026-v1'})
        .sign(RSAPrivateKey(key ?? _priv), algorithm: JWTAlgorithm.RS256, noIssueAt: true);

VerifiedLicense _verify(String jws, {DateTime? now, DateTime? lastSeen}) => verifyLicense(
      jws,
      expectedDeviceId: 'dev-1',
      expectedTenantId: 'ten-1',
      now: now ?? _t0.add(const Duration(hours: 1)),
      lastSeen: lastSeen,
      publicKeyPem: _pub,
    );

String _b64(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');

void main() {
  test('licencia válida: activa con sus módulos', () {
    final v = _verify(_sign(_claims()));
    expect(v.status, LicenseStatus.active);
    expect(v.modules, ['inventory', 'pos']);
    expect(v.canOperate, isTrue);
  });

  group('se rechaza (sin módulos)', () {
    final cases = <String, String Function()>{
      'payload alterado (agregar módulos)': () {
        final parts = _sign(_claims()).split('.');
        final forged = _claims()..['mods'] = ['inventory', 'pos', 'crm', 'agenda'];
        return '${parts[0]}.${_b64(forged)}.${parts[2]}';
      },
      'firmada con otra clave': () => _sign(_claims(), key: _attacker),
      'HS256 usando la clave pública como secreto (confusión de algoritmo)': () =>
          JWT(_claims(), header: {'typ': 'license+jwt', 'kid': 'omniserv-key-2026-v1'})
              .sign(SecretKey(_pub), algorithm: JWTAlgorithm.HS256, noIssueAt: true),
      'alg none': () => '${_b64({'alg': 'none', 'typ': 'license+jwt'})}.${_b64(_claims())}.',
      'un token de acceso (typ JWT) presentado como licencia': () => _sign(_claims(), typ: 'JWT'),
      'audiencia de dispositivo en lugar de licencia': () => _sign(_claims(aud: 'omniserv-device')),
      'emisor ajeno': () => _sign(_claims(iss: 'evil')),
      'licencia de otro dispositivo': () => _sign(_claims(did: 'dev-2')),
      'licencia de otro negocio': () => _sign(_claims(tid: 'ten-2')),
      'basura': () => 'no.es.jwt',
    };
    cases.forEach((name, build) {
      test(name, () {
        final v = _verify(build());
        expect(v.status, LicenseStatus.invalid);
        expect(v.visibleModules, isEmpty);
        expect(v.canOperate, isFalse);
      });
    });
  });

  test('vencida la gracia offline: solo lectura, módulos visibles', () {
    final v = _verify(_sign(_claims()), now: _t0.add(const Duration(days: 15)));
    expect(v.status, LicenseStatus.readOnly);
    expect(v.visibleModules, ['inventory', 'pos']);
    expect(v.canOperate, isFalse);
  });

  test('reloj atrasado respecto de la última hora vista: solo lectura', () {
    final v = _verify(
      _sign(_claims()),
      now: _t0.add(const Duration(days: 1)),
      lastSeen: _t0.add(const Duration(days: 10)),
    );
    expect(v.status, LicenseStatus.readOnly);
  });

  test('reloj anterior a la emisión de la licencia: solo lectura', () {
    final v = _verify(_sign(_claims()), now: _t0.subtract(const Duration(days: 2)));
    expect(v.status, LicenseStatus.readOnly);
  });

  test('pequeña diferencia de reloj (5 min) se tolera', () {
    final v = _verify(_sign(_claims()), now: _t0.subtract(const Duration(minutes: 5)));
    expect(v.status, LicenseStatus.active);
  });

  test('aviso de vencimiento cuando quedan menos de 3 días', () {
    final now = _t0.add(const Duration(days: 12));
    final v = _verify(_sign(_claims()), now: now);
    expect(v.status, LicenseStatus.active);
    expect(v.expiresSoon(now), isTrue);
    expect(_verify(_sign(_claims())).expiresSoon(_t0.add(const Duration(hours: 1))), isFalse);
  });

  test('en release sin clave inyectada, verifyLicense falla cerrado (sin clave por kid)', () {
    final v = verifyLicense(
      JWT(_claims(), header: {'typ': 'license+jwt', 'kid': 'kid-desconocido'})
          .sign(RSAPrivateKey(_priv), algorithm: JWTAlgorithm.RS256, noIssueAt: true),
      expectedDeviceId: 'dev-1',
      expectedTenantId: 'ten-1',
      now: _t0,
    );
    expect(v.status, LicenseStatus.invalid);
  });

  group('LicenseService', () {
    DeviceSession session(String license) => DeviceSession(
          deviceId: 'dev-1',
          tenantId: 'ten-1',
          tenantName: 'Demo',
          accessToken: 'a',
          refreshToken: 'r',
          license: license,
          modules: const [],
        );

    test('la última hora vista avanza con licencia activa y no retrocede', () async {
      final store = MemoryKeyValueStore();
      var now = _t0.add(const Duration(days: 3));
      final svc = LicenseService(store: store, clock: () => now, publicKeyPemForTests: _pub);
      final lic = _sign(_claims());

      expect((await svc.evaluate(session(lic))).status, LicenseStatus.active);
      expect(DateTime.parse(store.values['license_last_seen']!), now);

      // Alguien atrasa el reloj 2 días para estirar la gracia: solo lectura y la marca no retrocede.
      final saved = store.values['license_last_seen'];
      now = _t0.add(const Duration(days: 1));
      expect((await svc.evaluate(session(lic))).status, LicenseStatus.readOnly);
      expect(store.values['license_last_seen'], saved);
    });

    test('una licencia inválida no mueve la última hora vista', () async {
      final store = MemoryKeyValueStore();
      final svc = LicenseService(store: store, clock: () => _t0, publicKeyPemForTests: _pub);
      expect((await svc.evaluate(session(_sign(_claims(), key: _attacker)))).status, LicenseStatus.invalid);
      expect(store.values.containsKey('license_last_seen'), isFalse);
    });
  });
}
