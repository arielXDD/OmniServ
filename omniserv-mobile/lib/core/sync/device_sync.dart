import 'dart:async';

import 'package:drift/drift.dart';

import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/core/license/license_service.dart';
import 'package:omniserv_mobile/core/db/local_db.dart';
import 'package:omniserv_mobile/core/sync/outbox.dart';

class SyncReport {
  SyncReport({this.applied = 0, this.rejected = 0, this.pulled = false, this.error});

  final int applied;
  final int rejected;
  final bool pulled;

  /// Error de red/servidor (los eventos quedan pendientes y se reintenta después).
  final String? error;

  bool get ok => error == null;
}

/// Sincronización del teléfono activado (M2.2, M2.3):
/// 1. renueva la licencia (y con ella la gracia offline),
/// 2. sube el outbox a `/device/sync/batch`,
/// 3. baja los cambios con `/device/sync/pull?since=<cursor>`.
///
/// El orden importa: primero se sube lo hecho aquí y después se baja, para que las
/// existencias que llegan ya incluyan lo vendido o ajustado en este teléfono.
class DeviceSync {
  DeviceSync({required this.api, required this.db, this.license, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now,
        outbox = Outbox(db, clock: clock);

  final ApiClient api;
  final LocalDb db;
  final Outbox outbox;
  final LicenseService? license;
  final DateTime Function() _clock;

  static const kCursor = 'sync_cursor';
  static const kLastSync = 'last_sync_at';
  static const batchSize = 100;

  Future<SyncReport>? _running;

  /// Una sola sincronización a la vez: si ya hay una en curso, se espera esa.
  Future<SyncReport> run({bool renewLicense = true}) =>
      _running ??= _run(renewLicense).whenComplete(() => _running = null);

  Future<SyncReport> _run(bool renewLicense) async {
    var applied = 0, rejected = 0;
    try {
      final lic = license;
      if (renewLicense && lic != null) await lic.renew(api);
      final r = await push();
      applied = r.$1;
      rejected = r.$2;
      await pull();
      await db.setMeta(kLastSync, _clock().toUtc().toIso8601String());
      await outbox.purgeApplied();
      return SyncReport(applied: applied, rejected: rejected, pulled: true);
    } on DeviceRevokedException {
      rethrow;
    } on ApiException catch (e) {
      return SyncReport(applied: applied, rejected: rejected, error: e.message);
    } catch (_) {
      return SyncReport(applied: applied, rejected: rejected, error: 'Sin conexión con el servidor.');
    }
  }

  /// Sube los eventos pendientes en lotes. Devuelve (aplicados, rechazados).
  Future<(int, int)> push() async {
    var applied = 0, rejected = 0;
    while (true) {
      final batch = await db.pendingOutbox(limit: batchSize);
      if (batch.isEmpty) break;
      final ids = batch.map((e) => e.eventId).toList();
      final Map<String, dynamic> res;
      try {
        res = await api.postEncoded('/device/sync/batch', Outbox.batchBody(batch)) as Map<String, dynamic>;
      } on DeviceRevokedException {
        rethrow;
      } catch (e) {
        await outbox.markAttempt(ids, e is ApiException ? e.message : 'sin conexión');
        rethrow;
      }
      final now = _clock().toUtc();
      final rejectedItems = <String, String>{
        for (final r in (res['rejected_items'] as List? ?? const []))
          (r as Map)['event_id'] as String: (r['reason'] ?? 'rechazado').toString(),
      };
      for (final entry in rejectedItems.entries) {
        await outbox.markRejected(entry.key, entry.value, now);
      }
      final ok = ids.where((id) => !rejectedItems.containsKey(id));
      await outbox.markApplied(ok, now);
      applied += ok.length;
      rejected += rejectedItems.length;
      if (batch.length < batchSize) break;
    }
    return (applied, rejected);
  }

  /// Baja los cambios desde el último cursor (o todo, la primera vez).
  Future<void> pull() async {
    final cursor = await db.getMeta(kCursor);
    final path = cursor == null ? '/device/sync/pull' : '/device/sync/pull?since=${Uri.encodeQueryComponent(cursor)}';
    final data = await api.get(path) as Map<String, dynamic>;
    await applyPull(data);
  }

  /// Aplica una respuesta de pull en una sola transacción.
  Future<void> applyPull(Map<String, dynamic> data) => db.transaction(() async {
        final full = data['full'] == true;

        final emp = data['employees'] as Map<String, dynamic>? ?? const {};
        if (full) await db.delete(db.employees).go();
        await db.upsertEmployees([
          for (final e in (emp['upserts'] as List? ?? const []))
            EmployeesCompanion.insert(
              id: e['id'] as String,
              fullName: e['full_name'] as String,
              role: e['role'] as String,
              pinHash: Value(e['pin_hash'] as String?),
            ),
        ]);
        await db.deleteEmployeeIds([...(emp['deletes'] as List? ?? const []).cast<String>()]);

        final cat = data['catalog'] as Map<String, dynamic>?;
        if (cat == null) {
          // La licencia ya no incluye inventario ni punto de venta: no se guarda catálogo.
          await db.delete(db.catalogItems).go();
        } else {
          if (full) await db.delete(db.catalogItems).go();
          await db.upsertCatalog([
            for (final i in (cat['upserts'] as List? ?? const []))
              CatalogItemsCompanion.insert(
                id: i['id'] as String,
                name: i['name'] as String,
                sku: Value((i['sku'] as String?) ?? ''),
                barcode: Value((i['barcode'] as String?) ?? ''),
                type: Value((i['type'] as String?) ?? 'product'),
                unit: Value((i['unit'] as String?) ?? ''),
                basePrice: Value((i['base_price'] as num?)?.toDouble() ?? 0),
                taxRatePct: Value((i['tax_rate_pct'] as num?)?.toDouble() ?? 0),
                stock: Value((i['stock'] as num?)?.toDouble()),
                minStock: Value((i['min_stock'] as num?)?.toDouble()),
                version: Value((i['catalog_version'] as num?)?.toInt() ?? 0),
              ),
          ]);
          await db.deleteCatalogIds([...(cat['deletes'] as List? ?? const []).cast<String>()]);
        }
        await db.setMeta(kCursor, data['cursor'] as String);
      });

  Future<DateTime?> lastSyncAt() async {
    final raw = await db.getMeta(kLastSync);
    return raw == null ? null : DateTime.tryParse(raw);
  }
}
