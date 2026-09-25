import 'dart:convert';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

import 'package:omniserv_mobile/core/config/license_keys.dart';

/// Verificación offline de la licencia del dispositivo (M1.7).
///
/// La app muestra SOLO los módulos de una licencia verificada con la clave pública
/// embebida. Nada de lo que diga `/device/me` o la sesión guardada habilita módulos.
///
/// Estados:
///   - [LicenseStatus.active]   firma válida y vigente: se puede operar.
///   - [LicenseStatus.readOnly] firma válida pero venció la gracia offline (14 días sin
///     sincronizar) o el reloj del teléfono fue atrasado: se puede consultar pero no
///     registrar operaciones hasta sincronizar.
///   - [LicenseStatus.invalid]  firma, emisor, audiencia, dispositivo o negocio no
///     coinciden: no se habilita ningún módulo.
enum LicenseStatus { active, readOnly, invalid }

const licenseIssuer = 'omniserv';
const licenseAudience = 'omniserv-license';

/// Tolerancia para diferencias de reloj entre el servidor y el teléfono.
const clockSkew = Duration(minutes: 10);

/// Aviso de "sincroniza pronto" cuando quedan menos de estos días de gracia.
const expiringSoon = Duration(days: 3);

class VerifiedLicense {
  const VerifiedLicense({
    required this.status,
    this.modules = const [],
    this.tenantName = '',
    this.plan = '',
    this.issuedAt,
    this.expiresAt,
    this.reason,
  });

  final LicenseStatus status;
  final List<String> modules;
  final String tenantName;
  final String plan;
  final DateTime? issuedAt;
  final DateTime? expiresAt;

  /// Explicación para la persona (por qué no está activa).
  final String? reason;

  bool get canOperate => status == LicenseStatus.active;
  bool get isValid => status != LicenseStatus.invalid;

  /// Módulos visibles: los de la licencia si es válida (aunque sea de solo lectura).
  List<String> get visibleModules => isValid ? modules : const [];

  bool expiresSoon(DateTime now) =>
      status == LicenseStatus.active && expiresAt != null && expiresAt!.difference(now) < expiringSoon;

  static VerifiedLicense invalid(String reason) =>
      VerifiedLicense(status: LicenseStatus.invalid, reason: reason);
}

Map<String, dynamic>? _header(String jws) {
  final parts = jws.split('.');
  if (parts.length != 3) return null;
  try {
    return jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[0])))) as Map<String, dynamic>;
  } catch (_) {
    return null;
  }
}

DateTime? _time(Object? v) =>
    v is num ? DateTime.fromMillisecondsSinceEpoch((v * 1000).toInt(), isUtc: true) : null;

/// Verifica la licencia. Función pura para poder probarla:
///   - [now]: hora actual del teléfono (UTC).
///   - [lastSeen]: la mayor hora "confiable" registrada antes (para detectar que el
///     reloj se atrasó a propósito para estirar la gracia).
///   - [publicKeyPem]: solo para tests; por defecto la clave embebida por `kid`.
VerifiedLicense verifyLicense(
  String jws, {
  required String expectedDeviceId,
  required String expectedTenantId,
  required DateTime now,
  DateTime? lastSeen,
  String? publicKeyPem,
}) {
  final header = _header(jws);
  if (header == null) return VerifiedLicense.invalid('Licencia con formato inválido.');
  // Solo RS256 con la clave conocida: evita la confusión de algoritmo (HS256 / none).
  if (header['alg'] != 'RS256') return VerifiedLicense.invalid('Algoritmo de licencia no permitido.');
  if (header['typ'] != 'license+jwt') return VerifiedLicense.invalid('El token no es una licencia.');
  final pem = publicKeyPem ?? licensePublicKeyFor(header['kid'] as String?);
  if (pem == null) return VerifiedLicense.invalid('No hay clave para verificar esta licencia.');

  final JWT jwt;
  try {
    jwt = JWT.verify(
      jws,
      RSAPublicKey(pem),
      checkHeaderType: false, // typ = license+jwt, ya comprobado arriba
      checkExpiresIn: false, // el vencimiento se evalúa abajo (gracia → solo lectura)
      checkNotBefore: false,
      audience: Audience.one(licenseAudience),
      issuer: licenseIssuer,
    );
  } catch (_) {
    return VerifiedLicense.invalid('La firma de la licencia no es válida.');
  }
  final p = jwt.payload;
  if (p is! Map) return VerifiedLicense.invalid('Licencia sin datos.');
  if (p['did'] != expectedDeviceId || p['sub'] != expectedDeviceId) {
    return VerifiedLicense.invalid('La licencia es de otro dispositivo.');
  }
  if (p['tid'] != expectedTenantId) return VerifiedLicense.invalid('La licencia es de otro negocio.');
  final iat = _time(p['iat']);
  final exp = _time(p['exp']);
  if (iat == null || exp == null) return VerifiedLicense.invalid('Licencia sin fechas.');

  final modules = ((p['mods'] as List?) ?? const []).whereType<String>().toList();
  VerifiedLicense result(LicenseStatus s, [String? reason]) => VerifiedLicense(
        status: s,
        modules: modules,
        tenantName: (p['tname'] as String?) ?? '',
        plan: (p['plan'] as String?) ?? '',
        issuedAt: iat,
        expiresAt: exp,
        reason: reason,
      );

  // Reloj atrasado: antes de la emisión de la licencia o de la última hora vista.
  final floor = [iat, ?lastSeen].reduce((a, b) => a.isAfter(b) ? a : b);
  if (now.isBefore(floor.subtract(clockSkew))) {
    return result(LicenseStatus.readOnly,
        'La hora del teléfono no es correcta. Corrígela y sincroniza para seguir operando.');
  }
  if (!now.isBefore(exp)) {
    return result(LicenseStatus.readOnly,
        'Pasaron más de ${exp.difference(iat).inDays} días sin sincronizar. Conéctate a internet para seguir operando.');
  }
  return result(LicenseStatus.active);
}
