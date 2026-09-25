import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/core/license/license_service.dart';
import 'package:omniserv_mobile/core/db/encrypted_db.dart';
import 'package:omniserv_mobile/core/device_runtime.dart';
import 'package:omniserv_mobile/core/sync/device_sync.dart';

/// Sincronización en segundo plano (M2.5): cada ~15 min (mínimo de Android) y solo
/// con red, aunque la app esté cerrada. Sube el outbox y baja los cambios.
///
/// Corre en otro isolate: abre su propia conexión a la base cifrada (misma clave del
/// almacén seguro) y la cierra al terminar. Si coincide con una sync de la app, el
/// servidor descarta los eventos repetidos (idempotencia por event_id).
class BackgroundSync {
  static const uniqueName = 'omniserv-device-sync';
  static const taskName = 'deviceSync';

  // iOS necesita BGTaskScheduler en Info.plist y AppDelegate: pendiente hasta tener
  // firma de iOS (ver RELEASE.md). Por ahora solo Android.
  static bool get supported => Platform.isAndroid;

  static Future<void> init() async {
    if (!supported) return;
    await Workmanager().initialize(backgroundSyncDispatcher);
  }

  /// Programa la tarea periódica (se llama al terminar la descarga inicial y al abrir la app).
  static Future<void> schedule() async {
    if (!supported) return;
    await Workmanager().registerPeriodicTask(
      uniqueName,
      taskName,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      backoffPolicy: BackoffPolicy.exponential,
      backoffPolicyDelay: const Duration(minutes: 1),
    );
  }

  static Future<void> cancel() async {
    if (!supported) return;
    await Workmanager().cancelByUniqueName(uniqueName);
  }

  /// Una pasada de sync fuera de la app. Devuelve false para que el sistema reintente.
  static Future<bool> runOnce({ApiClient? client, EncryptedDb? db, LicenseService? license}) async {
    final c = client ?? api;
    final edb = db ?? EncryptedDb();
    final lic = license ?? licenseService;
    await c.init();
    if (c.device == null) {
      await cancel();
      return true;
    }
    try {
      final report = await DeviceSync(api: c, db: await edb.db, license: lic).run();
      return report.ok;
    } on DeviceRevokedException {
      // Desvinculado desde el panel: borrado remoto también en segundo plano.
      await DeviceRuntime(db: edb, client: c, license: lic).wipe();
      await cancel();
      return true;
    } finally {
      await edb.close();
    }
  }
}

@pragma('vm:entry-point')
void backgroundSyncDispatcher() {
  Workmanager().executeTask((task, _) async {
    WidgetsFlutterBinding.ensureInitialized();
    if (task != BackgroundSync.taskName) return true;
    try {
      return await BackgroundSync.runOnce();
    } catch (_) {
      return false;
    }
  });
}
