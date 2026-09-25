import 'package:omniserv_mobile/core/models/device_session.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/core/license/license.dart';
import 'package:omniserv_mobile/core/security/secure_store.dart';

/// Estado de la licencia del teléfono (M1.7): verifica, renueva y recuerda la
/// última hora confiable para detectar que el reloj se atrasó.
class LicenseService {
  LicenseService({KeyValueStore? store, DateTime Function()? clock, String? publicKeyPemForTests})
      : _store = store ?? SecureKeyValueStore(),
        _clock = clock ?? (() => DateTime.now().toUtc()),
        _testKey = publicKeyPemForTests;

  static const _kLastSeen = 'license_last_seen';

  final KeyValueStore _store;
  final DateTime Function() _clock;
  final String? _testKey;

  /// Evalúa la licencia guardada en la sesión. Si está activa, avanza la "última
  /// hora vista" (nunca hacia atrás).
  Future<VerifiedLicense> evaluate(DeviceSession s) async {
    final now = _clock();
    final raw = await _store.read(_kLastSeen);
    final lastSeen = raw == null ? null : DateTime.tryParse(raw)?.toUtc();
    final v = verifyLicense(
      s.license,
      expectedDeviceId: s.deviceId,
      expectedTenantId: s.tenantId,
      now: now,
      lastSeen: lastSeen,
      publicKeyPem: _testKey,
    );
    if (v.canOperate && (lastSeen == null || now.isAfter(lastSeen))) {
      await _store.write(_kLastSeen, now.toIso8601String());
    }
    return v;
  }

  /// Pide una licencia nueva al servidor (en cada sincronización) y la evalúa.
  /// Solo se guarda si su firma es válida para este dispositivo.
  Future<VerifiedLicense> renew(ApiClient client) async {
    final s = client.device;
    if (s == null) return VerifiedLicense.invalid('El teléfono no está activado.');
    final data = await client.get('/device/license') as Map<String, dynamic>;
    final updated = s.copyWith(license: data['license'] as String);
    final v = await evaluate(updated);
    if (v.isValid) {
      await client.saveDeviceSession(updated.copyWith(modules: v.modules));
    }
    return v;
  }

  Future<void> clear() => _store.delete(_kLastSeen);
}

final licenseService = LicenseService();
