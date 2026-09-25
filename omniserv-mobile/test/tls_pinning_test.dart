import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omniserv_mobile/core/config/tls_anchors.dart';
import 'package:omniserv_mobile/core/net/tls_pinning.dart';

/// Hace un GET y devuelve "ok" o el tipo de error de TLS.
Future<String> probe(HttpClient client, String url) async {
  try {
    final req = await client.getUrl(Uri.parse(url));
    final res = await req.close();
    await res.drain<void>();
    return 'ok';
  } on HandshakeException {
    return 'handshake';
  } on TlsException {
    return 'tls';
  } finally {
    client.close(force: true);
  }
}

void main() {
  test('las anclas por defecto son ISRG Root X1, X2, YR y YE y cargan en el SecurityContext', () {
    expect(defaultTrustAnchorsPem, hasLength(4));
    expect(isrgRootX1Pem, contains('BEGIN CERTIFICATE'));
    expect(isrgRootX2Pem, contains('BEGIN CERTIFICATE'));
    expect(() => pinnedSecurityContext(), returnsNormally);
    expect(trustAnchors(), defaultTrustAnchorsPem);
  });

  test('un ancla inválida no se acepta en silencio', () {
    expect(() => pinnedSecurityContext(['no es un certificado']), throwsA(isA<TlsException>()));
  });

  test('en debug (tests) el pinning no está activo salvo TLS_PINNING=true', () {
    expect(tlsPinningEnabled, isFalse);
    expect(base64.encode([1]), isNotEmpty);
  });

  // Prueba real contra internet: OMNISERV_NET_TEST=1 flutter test test/tls_pinning_test.dart
  final net = Platform.environment['OMNISERV_NET_TEST'] == '1';

  test('con pinning: acepta un certificado de Let\'s Encrypt', () async {
    expect(await probe(pinnedHttpClient(), 'https://letsencrypt.org/'), 'ok');
  }, skip: net ? false : 'OMNISERV_NET_TEST=1');

  test('con pinning: rechaza un certificado VÁLIDO de otra CA pública', () async {
    expect(await probe(pinnedHttpClient(), 'https://www.google.com/'), 'handshake');
  }, skip: net ? false : 'OMNISERV_NET_TEST=1');

  test('control: sin pinning el mismo sitio sí conecta', () async {
    expect(await probe(HttpClient(), 'https://www.google.com/'), 'ok');
  }, skip: net ? false : 'OMNISERV_NET_TEST=1');

  test("con una CA ajena como única ancla, un sitio de Let's Encrypt se rechaza (los pines se respetan)", () async {
    final other = File('test/fixtures/unrelated_ca.pem').readAsStringSync();
    expect(await probe(pinnedHttpClient([other]), 'https://letsencrypt.org/'), 'handshake');
  }, skip: net ? false : 'OMNISERV_NET_TEST=1');

  test("respaldo: con SOLO X2 la cadena actual de Let's Encrypt (YE2 → Root YE → X2) conecta", () async {
    expect(await probe(pinnedHttpClient([isrgRootX2Pem]), 'https://letsencrypt.org/'), 'ok');
  }, skip: net ? false : 'OMNISERV_NET_TEST=1');

  test('siguiente generación: con SOLO Root YE la misma cadena conecta', () async {
    expect(await probe(pinnedHttpClient([isrgRootYePem]), 'https://letsencrypt.org/'), 'ok');
  }, skip: net ? false : 'OMNISERV_NET_TEST=1');
}
