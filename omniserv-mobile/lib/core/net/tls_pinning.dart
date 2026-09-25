import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import 'package:omniserv_mobile/core/config/tls_anchors.dart';

/// Pinning TLS de la app (F2.4, hallazgo M3).
///
/// Antes: se abría OTRO socket para leer el certificado (la petición real iba por una
/// conexión distinta: TOCTOU) y se comparaba el hash del certificado COMPLETO, que
/// cambia en cada renovación de Let's Encrypt.
///
/// Ahora: *pinning de anclas de confianza* en la MISMA conexión. El `SecurityContext`
/// del cliente no carga las raíces del sistema, solo las de [defaultTrustAnchorsPem]
/// (ISRG Root X1 + X2 de respaldo). BoringSSL valida la cadena y el nombre del host
/// como siempre, pero únicamente hasta esas raíces, y `badCertificateCallback`
/// rechaza cualquier excepción. Sobrevive a las renovaciones del certificado (cambie
/// o no la clave) y a la rotación de los intermedios de Let's Encrypt.
///
/// Se activa siempre en release. En debug se puede probar con
/// `--dart-define=TLS_PINNING=true`.
const _forcePinning = bool.fromEnvironment('TLS_PINNING');
const _anchorsOverrideB64 = String.fromEnvironment('TLS_TRUST_ANCHORS_B64');

bool get tlsPinningEnabled => kReleaseMode || _forcePinning;

/// Raíces en las que confía la app: las del build (si se inyectaron) o las por defecto.
List<String> trustAnchors() {
  if (_anchorsOverrideB64.isNotEmpty) {
    try {
      final pem = utf8.decode(base64.decode(_anchorsOverrideB64));
      final certs = RegExp(r'-----BEGIN CERTIFICATE-----[\s\S]+?-----END CERTIFICATE-----')
          .allMatches(pem)
          .map((m) => m.group(0)!)
          .toList();
      if (certs.isNotEmpty) return certs;
    } catch (_) {
      // Un override mal formado no debe dejar la app sin pinning: se usan las por defecto.
    }
  }
  return defaultTrustAnchorsPem;
}

/// `SecurityContext` que solo confía en [anchors] (sin las raíces del sistema).
SecurityContext pinnedSecurityContext([List<String>? anchors]) {
  final ctx = SecurityContext(withTrustedRoots: false);
  for (final pem in anchors ?? trustAnchors()) {
    ctx.setTrustedCertificatesBytes(utf8.encode(pem));
  }
  return ctx;
}

/// `HttpClient` de dart:io con el pinning aplicado.
HttpClient pinnedHttpClient([List<String>? anchors]) {
  final c = HttpClient(context: pinnedSecurityContext(anchors));
  // Nunca se acepta un certificado que no encadene a las anclas (ni para depurar).
  c.badCertificateCallback = (cert, host, port) => false;
  c.connectionTimeout = const Duration(seconds: 10);
  return c;
}

/// Cliente HTTP de la app: con pinning en release, normal en desarrollo
/// (la API local corre por HTTP o con la CA interna de Caddy).
http.Client createAppHttpClient() => tlsPinningEnabled ? IOClient(pinnedHttpClient()) : http.Client();
