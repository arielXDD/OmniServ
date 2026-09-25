import 'package:flutter_test/flutter_test.dart';
import 'package:omniserv_mobile/core/config/env.dart';

void main() {
  group('normalizeApiBaseUrl', () {
    test('dominios sin esquema van por HTTPS', () {
      expect(normalizeApiBaseUrl('api.tunegocio.com'), 'https://api.tunegocio.com/api/v1');
      expect(normalizeApiBaseUrl('api.tunegocio.com/'), 'https://api.tunegocio.com/api/v1');
    });

    test('localhost e IPs privadas (solo desarrollo) van por HTTP', () {
      expect(normalizeApiBaseUrl('192.168.1.20:8080'), 'http://192.168.1.20:8080/api/v1');
      expect(normalizeApiBaseUrl('10.0.2.2:8080'), 'http://10.0.2.2:8080/api/v1');
      expect(normalizeApiBaseUrl('localhost:8080'), 'http://localhost:8080/api/v1');
    });

    test('una IP pública sin esquema no se degrada a HTTP', () {
      expect(normalizeApiBaseUrl('203.0.113.5'), 'https://203.0.113.5/api/v1');
    });

    test('respeta el esquema explícito, corrige el punto antes del puerto y no duplica /api/v1', () {
      expect(normalizeApiBaseUrl('https://api.x.com/api/v1'), 'https://api.x.com/api/v1');
      expect(normalizeApiBaseUrl('http://192.168.1.20.8080'), 'http://192.168.1.20:8080/api/v1');
    });
  });

  group('releaseConfigProblems', () {
    test('en debug no se exige nada', () {
      expect(releaseConfigProblems(release: false, apiBaseUrl: '', licenseKey: ''), isEmpty);
    });

    test('release sin URL ni clave: dos problemas', () {
      expect(releaseConfigProblems(release: true, apiBaseUrl: '', licenseKey: ''), hasLength(2));
    });

    test('release con URL http: se rechaza', () {
      final p = releaseConfigProblems(release: true, apiBaseUrl: 'http://api.x.com', licenseKey: 'abc');
      expect(p.single, contains('https'));
    });

    test('release bien configurado', () {
      expect(releaseConfigProblems(release: true, apiBaseUrl: 'https://api.x.com', licenseKey: 'abc'), isEmpty);
    });
  });
}
