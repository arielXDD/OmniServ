import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Datos descargados por el teléfono activado (M1.6).
///
/// TEMPORAL: se guardan como JSON en la carpeta privada de la app. En M2.1 pasan a
/// la base local cifrada (Drift + SQLCipher). Solo se guarda el catálogo (sin
/// costos ni datos personales).
class DeviceData {
  DeviceData({Future<Directory> Function()? dir}) : _dir = dir ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _dir;

  static const _catalogFile = 'catalog_cache.json';
  static String _doneKey(String deviceId) => 'device_download_done_$deviceId';

  Future<File> _file() async => File('${(await _dir()).path}${Platform.pathSeparator}$_catalogFile');

  Future<void> saveCatalog(Map<String, dynamic> catalog) async {
    final f = await _file();
    await f.parent.create(recursive: true);
    await f.writeAsString(jsonEncode(catalog), flush: true);
  }

  Future<Map<String, dynamic>?> loadCatalog() async {
    try {
      final f = await _file();
      if (!await f.exists()) return null;
      return jsonDecode(await f.readAsString()) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<bool> isDownloadDone(String deviceId) async =>
      (await SharedPreferences.getInstance()).getBool(_doneKey(deviceId)) ?? false;

  Future<void> markDownloadDone(String deviceId) async =>
      (await SharedPreferences.getInstance()).setBool(_doneKey(deviceId), true);

  /// Borrado local completo (desvinculación / borrado remoto, M1.8).
  Future<void> wipe() async {
    try {
      final f = await _file();
      if (await f.exists()) await f.delete();
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    for (final k in prefs.getKeys().where((k) => k.startsWith('device_download_done_')).toList()) {
      await prefs.remove(k);
    }
  }
}

final deviceData = DeviceData();
