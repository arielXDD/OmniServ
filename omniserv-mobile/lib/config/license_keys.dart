/// Claves públicas para verificar la licencia firmada del dispositivo (M1.7).
///
/// La licencia (JWS RS256) la firma la API con su clave privada; la app la verifica
/// offline con la clave pública correspondiente, por `kid`.
///
/// - En desarrollo se usa la clave de `omniserv-api/keys/public.pem` (pública, no es secreto).
/// - En release la clave DEBE inyectarse al compilar, en base64 del PEM:
///     flutter build apk --dart-define=LICENSE_PUBKEY_B64=$(base64 -w0 public.pem)
///   Sin ella, en release ninguna licencia se considera válida (falla cerrado).
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';

const licenseKeyId = 'omniserv-key-2026-v1';

const _injectedPemB64 = String.fromEnvironment('LICENSE_PUBKEY_B64');

const _devPublicKeyPem = '''
-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA3qdYQhPLVIBdq4m5EM+s
h+gEdTk7Q/yp8aJRF9RePvwgh2I+J9+lE9jrGBVzjcNoLxTGuueLiwzk3KmQ/lO7
aTyjj4rhOif54UmtWC1s0jxqFF76OQqGO5LiknTiC7ak0qAAMLc30s4Ei6I4+ulQ
i1zbTwEQEBZekBOnuQU+pzswbo1/9drR2tj9puCB4n+UiYVPzy6VwXZVVj2VufPq
AIIf59euKVvdqOU3YJUFlc2kYWnXaIX+iAyS65v2K9Glf4+PtUZpbepGa4N/vBSF
2mFexXv+XosHvA9vENVZnZzUAgu1HcsOKQN2PN+FAnU2n/diy9RgzKyB9dO8F9yt
WQIDAQAB
-----END PUBLIC KEY-----
''';

/// Devuelve el PEM de la clave pública para un `kid`, o null si no hay una válida.
String? licensePublicKeyFor(String? kid) {
  if (kid != licenseKeyId) return null;
  if (_injectedPemB64.isNotEmpty) {
    try {
      return utf8.decode(base64.decode(_injectedPemB64));
    } catch (_) {
      return null;
    }
  }
  return kReleaseMode ? null : _devPublicKeyPem;
}
