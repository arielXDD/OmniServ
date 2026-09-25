import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/core/license/license_service.dart';
import 'package:omniserv_mobile/core/auth/employee_session.dart';
import 'package:omniserv_mobile/core/db/encrypted_db.dart';
import 'package:omniserv_mobile/core/db/local_db.dart';
import 'package:omniserv_mobile/core/sync/device_sync.dart';

/// Piezas del teléfono activado que comparten las pantallas: base local cifrada
/// (M2.1), sincronización (M2.2/M2.3) y empleado con PIN (M2.4).
class DeviceRuntime {
  DeviceRuntime({EncryptedDb? db, ApiClient? client, LicenseService? license})
      : _edb = db ?? encryptedDb,
        _api = client ?? api,
        _license = license ?? licenseService;

  final EncryptedDb _edb;
  final ApiClient _api;
  final LicenseService _license;

  DeviceSync? _sync;
  EmployeeSession? _session;

  static const _kDownloadDone = 'download_done_device';

  Future<LocalDb> get db => _edb.db;

  Future<DeviceSync> get sync async => _sync ??= DeviceSync(api: _api, db: await db, license: _license);

  Future<EmployeeSession> get session async => _session ??= EmployeeSession(await db);

  /// La descarga inicial terminó para ESTE dispositivo (se guarda en la base cifrada:
  /// si la base se pierde, se vuelve a descargar).
  Future<bool> isDownloadDone(String deviceId) async => (await (await db).getMeta(_kDownloadDone)) == deviceId;

  Future<void> markDownloadDone(String deviceId) async => (await db).setMeta(_kDownloadDone, deviceId);

  /// Borrado remoto / desvinculación (M1.8): base cifrada y su clave, estado de la
  /// licencia y restos del almacenamiento anterior a M2.1.
  Future<void> wipe() async {
    _session?.lock();
    _session = null;
    _sync = null;
    await _edb.wipe();
    await _license.clear();
    await _wipeLegacy();
  }

  /// Catálogo en JSON (M1.6, temporal) y marcas en SharedPreferences: ya no se usan.
  static Future<void> _wipeLegacy() async {
    try {
      final dir = await getApplicationSupportDirectory();
      final f = File('${dir.path}${Platform.pathSeparator}catalog_cache.json');
      if (await f.exists()) await f.delete();
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final k in prefs.getKeys().where((k) => k.startsWith('device_download_done_')).toList()) {
        await prefs.remove(k);
      }
    } catch (_) {}
  }

  /// Al iniciar: borra el JSON temporal de M1.6 (el catálogo se vuelve a bajar a la base).
  static Future<void> cleanupLegacy() => _wipeLegacy();
}

final deviceRuntime = DeviceRuntime();
