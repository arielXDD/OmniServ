import 'dart:convert';

/// Sesión de un teléfono activado con código de plantilla (M1.3).
///
/// El teléfono NO es un usuario: sus tokens solo sirven en `/device/*` y para
/// renovar la sesión. Se guarda completa en almacenamiento seguro.
class DeviceSession {
  DeviceSession({
    required this.deviceId,
    required this.tenantId,
    required this.tenantName,
    required this.accessToken,
    required this.refreshToken,
    required this.license,
    required this.modules,
  });

  final String deviceId;
  final String tenantId;
  final String tenantName;
  final String accessToken;
  final String refreshToken;

  /// Licencia firmada (JWS). Su verificación con la clave pública embebida es M1.7.
  final String license;
  final List<String> modules;

  /// Construye la sesión desde la respuesta de `/activation/redeem` o `/activation/refresh`.
  factory DeviceSession.fromResponse(Map<String, dynamic> j) => DeviceSession(
        deviceId: j['device_id'] as String,
        tenantId: j['tenant_id'] as String,
        tenantName: (j['tenant_name'] as String?) ?? '',
        accessToken: j['access_token'] as String,
        refreshToken: j['refresh_token'] as String,
        license: j['license'] as String,
        modules: ((j['modules'] as List?) ?? const []).cast<String>(),
      );

  Map<String, dynamic> toJson() => {
        'device_id': deviceId,
        'tenant_id': tenantId,
        'tenant_name': tenantName,
        'access_token': accessToken,
        'refresh_token': refreshToken,
        'license': license,
        'modules': modules,
      };

  String encode() => jsonEncode(toJson());

  static DeviceSession? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return DeviceSession.fromResponse(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  DeviceSession copyWith({String? license, List<String>? modules}) => DeviceSession(
        deviceId: deviceId,
        tenantId: tenantId,
        tenantName: tenantName,
        accessToken: accessToken,
        refreshToken: refreshToken,
        license: license ?? this.license,
        modules: modules ?? this.modules,
      );
}
