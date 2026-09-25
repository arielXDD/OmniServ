/// Configuración del build (F2.3), inyectada con `--dart-define`:
///
///   API_BASE_URL        https://api.tunegocio.com   (obligatoria en release, solo HTTPS)
///   LICENSE_PUBKEY_B64  clave pública de licencias   (obligatoria en release, ver license_keys.dart)
///
/// En release la URL del servidor es fija: la persona NO puede cambiarla desde la app
/// (antes se podía apuntar la app a cualquier servidor, hallazgo H7). En desarrollo se
/// puede editar para usar la IP de la PC en la red local.
library;

import 'package:flutter/foundation.dart';

const _definedApiBaseUrl = String.fromEnvironment('API_BASE_URL');
const _definedLicenseKey = String.fromEnvironment('LICENSE_PUBKEY_B64');

/// true si la persona puede cambiar la dirección del servidor (solo desarrollo).
bool get serverUrlEditable => !kReleaseMode;

/// URL base inicial de la API (incluye /api/v1), o null si no se definió.
String? get configuredApiBaseUrl => _definedApiBaseUrl.isEmpty ? null : normalizeApiBaseUrl(_definedApiBaseUrl);

/// Normaliza lo que escribe una persona o el valor del build:
///   - sin esquema: https:// (http:// solo para localhost e IPs privadas, en desarrollo)
///   - corrige "192.168.1.5.8080" → "192.168.1.5:8080"
///   - agrega /api/v1
String normalizeApiBaseUrl(String raw) {
  var s = raw.trim();
  if (!s.startsWith('http://') && !s.startsWith('https://')) {
    s = '${_looksLocal(s) ? 'http' : 'https'}://$s';
  }
  final dotPort = RegExp(r'^(https?://\d+\.\d+\.\d+\.\d+)\.(\d{2,5})(.*)$');
  if (dotPort.hasMatch(s)) {
    s = s.replaceAllMapped(dotPort, (m) => '${m[1]}:${m[2]}${m[3]}');
  }
  while (s.endsWith('/')) {
    s = s.substring(0, s.length - 1);
  }
  if (!s.endsWith('/api/v1')) s = '$s/api/v1';
  return s;
}

bool _looksLocal(String hostPart) {
  final host = hostPart.split('/').first.split(':').first;
  if (host == 'localhost' || host == '127.0.0.1' || host == '10.0.2.2') return true;
  return RegExp(r'^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.)').hasMatch(host);
}

/// Problemas de configuración que impiden usar un build de release de forma segura.
/// Lista vacía = todo bien. En debug no se exige nada.
List<String> releaseConfigProblems({bool? release, String? apiBaseUrl, String? licenseKey}) {
  final isRelease = release ?? kReleaseMode;
  if (!isRelease) return const [];
  final url = apiBaseUrl ?? _definedApiBaseUrl;
  final key = licenseKey ?? _definedLicenseKey;
  final problems = <String>[];
  if (url.isEmpty) {
    problems.add('Falta API_BASE_URL (dirección del servidor).');
  } else if (!url.startsWith('https://')) {
    problems.add('API_BASE_URL debe usar https://.');
  }
  if (key.isEmpty) problems.add('Falta LICENSE_PUBKEY_B64 (clave pública de licencias).');
  return problems;
}
