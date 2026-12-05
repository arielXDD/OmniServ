import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:omniserv_mobile/core/db/encrypted_db.dart';
import 'package:omniserv_mobile/core/db/local_db.dart' show LocalDb, OutboxEvent;
import 'package:omniserv_mobile/core/sync/outbox.dart';
import 'package:omniserv_mobile/shared/models/models.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';

class OfflineSaleQueueItem {
  final String localId;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final double total;
  final String payMethod;
  final int itemsCount;

  OfflineSaleQueueItem({
    required this.localId,
    required this.payload,
    required this.createdAt,
    required this.total,
    required this.payMethod,
    required this.itemsCount,
  });

  factory OfflineSaleQueueItem.fromEvent(OutboxEvent e) {
    final p = jsonDecode(e.payload) as Map<String, dynamic>;
    final payments = (p['payments'] as List? ?? const []).cast<Map<String, dynamic>>();
    return OfflineSaleQueueItem(
      localId: e.eventId,
      payload: p,
      createdAt: e.clientTime,
      total: payments.fold(0.0, (s, x) => s + ((x['amount'] as num?)?.toDouble() ?? 0)),
      payMethod: payments.isEmpty ? 'cash' : (payments.first['method'] as String? ?? 'cash'),
      itemsCount: (p['items'] as List? ?? const []).length,
    );
  }
}

/// Datos offline del modo dueño (sesión con correo).
///
/// M2.2: antes todo iba en `SharedPreferences` en texto plano (incluidos clientes con
/// teléfono y correo). Ahora la caché va en la base local cifrada (SQLCipher) y las
/// ventas sin red en el outbox genérico (canal `user`, se envían a `/pos/sales`,
/// que es idempotente por `event_id`). Lo que hubiera en el formato viejo se migra
/// una vez y se borra.
class OfflineService {
  OfflineService({EncryptedDb? db}) : _edb = db ?? encryptedDb;

  final EncryptedDb _edb;
  bool _migrated = false;

  static const _catalogKey = 'omni_offline_catalog';
  static const _shiftKey = 'omni_offline_shift';
  static const _customersKey = 'omni_offline_customers';
  static const _queueKey = 'omni_offline_sales_queue';
  static const channel = 'user';

  Future<LocalDb> _db() async {
    final db = await _edb.db;
    if (!_migrated) {
      _migrated = true;
      await migrateLegacy(db);
    }
    return db;
  }

  /// Pasa la cola vieja de SharedPreferences al outbox y borra todas las claves viejas.
  static Future<int> migrateLegacy(LocalDb db) async {
    final prefs = await SharedPreferences.getInstance();
    var moved = 0;
    final raw = prefs.getString(_queueKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final outbox = Outbox(db);
        for (final j in (jsonDecode(raw) as List).cast<Map<String, dynamic>>()) {
          final payload = _normalizeLegacySale(j);
          await outbox.enqueue(
            type: 'sale.create',
            payload: payload,
            actorId: '',
            channel: channel,
            eventId: payload['event_id'] as String,
          );
          moved++;
        }
      } catch (_) {
        // Una entrada ilegible no debe impedir que la app arranque.
      }
    }
    for (final k in [_queueKey, _catalogKey, _customersKey, _shiftKey]) {
      await prefs.remove(k);
    }
    return moved;
  }

  /// Formato viejo (lines / pay_method, sin event_id) → formato de `/pos/sales`.
  static Map<String, dynamic> _normalizeLegacySale(Map<String, dynamic> item) {
    final raw = Map<String, dynamic>.from(item['payload'] as Map? ?? {});
    final localId = item['local_id'] as String? ?? '';
    raw['event_id'] ??= localId.isNotEmpty ? localId : 'off_${DateTime.now().microsecondsSinceEpoch}';
    if (raw.containsKey('lines') && !raw.containsKey('items')) {
      final lines = raw['lines'] as List? ?? [];
      raw['items'] = lines
          .map((l) => {
                'item_id': l['catalog_item_id'] ?? l['item_id'],
                'quantity': ((l['quantity'] as num?) ?? 1).toDouble(),
                'discount_pct': ((l['discount_pct'] as num?) ?? 0).toDouble(),
              })
          .toList();
      raw.remove('lines');
    }
    if (!raw.containsKey('payments')) {
      final total = (item['total'] as num?)?.toDouble() ?? 0;
      raw['payments'] = [
        {'method': raw['pay_method'] ?? item['pay_method'] ?? 'cash', 'amount': (total * 100).round() / 100.0}
      ];
      raw.remove('pay_method');
    }
    return raw;
  }

  // ─── Caché (cifrada) ─────────────────────────────────────────────────────

  Future<void> _put(String key, Object? value) async {
    final db = await _db();
    if (value == null) {
      await db.deleteBlob(key);
    } else {
      await db.setBlob(key, jsonEncode(value));
    }
  }

  Future<dynamic> _get(String key) async {
    final raw = await (await _db()).getBlob(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> cacheCatalog(List<CatalogItem> items) => _put('catalog', items.map((i) => i.toJson()).toList());

  Future<List<CatalogItem>> getCachedCatalog() async =>
      ((await _get('catalog')) as List? ?? const []).map((j) => CatalogItem.fromJson(j as Map<String, dynamic>)).toList();

  Future<void> cacheCustomers(List<Customer> items) => _put('customers', items.map((i) => i.toJson()).toList());

  Future<List<Customer>> getCachedCustomers() async =>
      ((await _get('customers')) as List? ?? const []).map((j) => Customer.fromJson(j as Map<String, dynamic>)).toList();

  Future<void> cacheShift(Shift? shift) => _put('shift', shift?.toJson());

  Future<Shift?> getCachedShift() async {
    final j = await _get('shift');
    return j is Map<String, dynamic> ? Shift.fromJson(j) : null;
  }

  /// Funciones activas de la membresía (D.15), para abrir la app sin conexión.
  Future<void> cacheModules(List<String> modules) => _put('modules', modules);

  Future<List<String>?> getCachedModules() async {
    final j = await _get('modules');
    return j is List ? j.map((e) => e.toString()).toList() : null;
  }

  /// Al cerrar sesión: fuera la caché con datos del negocio (las ventas pendientes se conservan).
  Future<void> clearCaches() async {
    final db = await _db();
    for (final k in ['catalog', 'customers', 'shift', 'modules']) {
      await db.deleteBlob(k);
    }
  }

  // ─── Ventas sin red (outbox, canal user) ─────────────────────────────────

  Future<List<OfflineSaleQueueItem>> getQueue() async =>
      (await (await _db()).pendingOutbox(channel: channel, limit: 1000)).map(OfflineSaleQueueItem.fromEvent).toList();

  Future<void> enqueueSale({
    required Map<String, dynamic> payload,
    required double total,
    required String payMethod,
    required int itemsCount,
  }) async {
    await Outbox(await _db()).enqueue(
      type: 'sale.create',
      payload: payload,
      actorId: '',
      channel: channel,
      eventId: payload['event_id'] as String?,
    );
  }

  /// Envía las ventas pendientes. Un rechazo de validación (4xx) se marca como
  /// rechazado para no bloquear la cola; sin red se deja para después.
  Future<int> syncQueue(ApiClient client) async {
    final db = await _db();
    final outbox = Outbox(db);
    var synced = 0;
    for (final e in await db.pendingOutbox(channel: channel, limit: 1000)) {
      try {
        await client.post('/pos/sales', jsonDecode(e.payload) as Map<String, dynamic>);
        await outbox.markApplied([e.eventId], DateTime.now().toUtc());
        synced++;
      } on ApiException catch (err) {
        final retryable = err.statusCode == 401 || err.statusCode == 408 || err.statusCode == 429 || err.statusCode >= 500;
        if (retryable) {
          await outbox.markAttempt([e.eventId], err.message);
          break;
        }
        await outbox.markRejected(e.eventId, err.message, DateTime.now().toUtc());
      } catch (_) {
        await outbox.markAttempt([e.eventId], 'sin conexión');
        break;
      }
    }
    return synced;
  }
}

final offline = OfflineService();
