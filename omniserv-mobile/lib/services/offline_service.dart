import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import 'api_client.dart';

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

  Map<String, dynamic> toJson() => {
        'local_id': localId,
        'payload': payload,
        'created_at': createdAt.toIso8601String(),
        'total': total,
        'pay_method': payMethod,
        'items_count': itemsCount,
      };

  factory OfflineSaleQueueItem.fromJson(Map<String, dynamic> json) => OfflineSaleQueueItem(
        localId: json['local_id'] as String? ?? '',
        payload: Map<String, dynamic>.from(json['payload'] as Map? ?? {}),
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? DateTime.now(),
        total: (json['total'] as num?)?.toDouble() ?? 0.0,
        payMethod: json['pay_method'] as String? ?? 'cash',
        itemsCount: (json['items_count'] as num?)?.toInt() ?? 0,
      );
}

class OfflineService {
  static const _catalogKey = 'omni_offline_catalog';
  static const _shiftKey = 'omni_offline_shift';
  static const _customersKey = 'omni_offline_customers';
  static const _queueKey = 'omni_offline_sales_queue';

  // ─── Cache Catálogo ────────────────────────────────────────────────────────
  Future<void> cacheCatalog(List<CatalogItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final list = items.map((i) => i.toJson()).toList();
    await prefs.setString(_catalogKey, jsonEncode(list));
  }

  Future<List<CatalogItem>> getCachedCatalog() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(_catalogKey);
    if (str == null || str.isEmpty) return [];
    try {
      final list = jsonDecode(str) as List;
      return list.map((j) => CatalogItem.fromJson(j as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  // ─── Cache Clientes ────────────────────────────────────────────────────────
  Future<void> cacheCustomers(List<Customer> items) async {
    final prefs = await SharedPreferences.getInstance();
    final list = items.map((i) => i.toJson()).toList();
    await prefs.setString(_customersKey, jsonEncode(list));
  }

  Future<List<Customer>> getCachedCustomers() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(_customersKey);
    if (str == null || str.isEmpty) return [];
    try {
      final list = jsonDecode(str) as List;
      return list.map((j) => Customer.fromJson(j as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  // ─── Cache Turno ───────────────────────────────────────────────────────────
  Future<void> cacheShift(Shift? shift) async {
    final prefs = await SharedPreferences.getInstance();
    if (shift == null) {
      await prefs.remove(_shiftKey);
    } else {
      await prefs.setString(_shiftKey, jsonEncode(shift.toJson()));
    }
  }

  Future<Shift?> getCachedShift() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(_shiftKey);
    if (str == null || str.isEmpty) return null;
    try {
      return Shift.fromJson(jsonDecode(str) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  // ─── Cola de Ventas Offline (Outbox) ───────────────────────────────────────
  Future<List<OfflineSaleQueueItem>> getQueue() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(_queueKey);
    if (str == null || str.isEmpty) return [];
    try {
      final list = jsonDecode(str) as List;
      return list.map((j) => OfflineSaleQueueItem.fromJson(j as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> enqueueSale({
    required Map<String, dynamic> payload,
    required double total,
    required String payMethod,
    required int itemsCount,
  }) async {
    final queue = await getQueue();
    final localId = 'off_${DateTime.now().millisecondsSinceEpoch}_${queue.length + 1}';
    queue.add(OfflineSaleQueueItem(
      localId: localId,
      payload: payload,
      createdAt: DateTime.now(),
      total: total,
      payMethod: payMethod,
      itemsCount: itemsCount,
    ));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_queueKey, jsonEncode(queue.map((q) => q.toJson()).toList()));
  }

  Future<void> removeSale(String localId) async {
    final queue = await getQueue();
    queue.removeWhere((item) => item.localId == localId);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_queueKey, jsonEncode(queue.map((q) => q.toJson()).toList()));
  }

  Future<int> syncQueue(ApiClient client) async {
    final queue = await getQueue();
    if (queue.isEmpty) return 0;

    int synced = 0;
    final remaining = <OfflineSaleQueueItem>[];

    for (final item in queue) {
      try {
        final raw = Map<String, dynamic>.from(item.payload);
        
        // Si el payload offline fue guardado con formato anterior (lines / pay_method), adaptarlo
        if (!raw.containsKey('event_id')) {
          raw['event_id'] = item.localId.isNotEmpty ? item.localId : 'off_${DateTime.now().microsecondsSinceEpoch}';
        }
        if (raw.containsKey('lines') && !raw.containsKey('items')) {
          final lines = raw['lines'] as List? ?? [];
          raw['items'] = lines.map((l) => {
            'item_id': l['catalog_item_id'] ?? l['item_id'],
            'quantity': ((l['quantity'] as num?) ?? 1).toDouble(),
            'discount_pct': ((l['discount_pct'] as num?) ?? 0).toDouble(),
          }).toList();
          raw.remove('lines');
        }
        if (!raw.containsKey('payments')) {
          final payMethod = raw['pay_method'] as String? ?? item.payMethod;
          raw['payments'] = [
            {
              'method': payMethod,
              'amount': (item.total * 100).round() / 100.0,
            }
          ];
          raw.remove('pay_method');
        }

        await client.post('/pos/sales', raw);
        synced++;
      } catch (e) {
        remaining.add(item);
      }
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_queueKey, jsonEncode(remaining.map((q) => q.toJson()).toList()));
    return synced;
  }


}

final offline = OfflineService();
