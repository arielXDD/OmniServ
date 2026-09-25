import 'package:drift/drift.dart';

part 'local_db.g.dart';

/// Catálogo descargado (sin costos). `stock` solo viene si la licencia incluye inventario.
class CatalogItems extends Table {
  TextColumn get id => text()();
  TextColumn get sku => text().withDefault(const Constant(''))();
  TextColumn get barcode => text().withDefault(const Constant(''))();
  TextColumn get name => text()();
  TextColumn get type => text().withDefault(const Constant('product'))();
  TextColumn get unit => text().withDefault(const Constant(''))();
  RealColumn get basePrice => real().withDefault(const Constant(0))();
  RealColumn get taxRatePct => real().withDefault(const Constant(0))();
  RealColumn get stock => real().nullable()();
  RealColumn get minStock => real().nullable()();
  IntColumn get version => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Empleados que pueden usar el teléfono con su PIN (M2.4). Solo el hash del PIN.
class Employees extends Table {
  TextColumn get id => text()();
  TextColumn get fullName => text()();
  TextColumn get role => text()();
  TextColumn get pinHash => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Outbox (M2.2): cada acción local se guarda aquí y se envía a `/device/sync/batch`.
class OutboxEvents extends Table {
  IntColumn get seq => integer().autoIncrement()();
  TextColumn get eventId => text().unique()();
  TextColumn get eventType => text()();

  /// `device`: teléfono activado → `/device/sync/batch`.
  /// `user`: sesión con correo (modo dueño) → `/pos/sales` (idempotente por event_id).
  TextColumn get channel => text().withDefault(const Constant('device'))();

  /// JSON exacto que se firma con SHA-256 (payload_hash) y se envía tal cual.
  TextColumn get payload => text()();
  TextColumn get actorId => text()();
  DateTimeColumn get clientTime => dateTime()();

  /// pending | applied | rejected
  TextColumn get status => text().withDefault(const Constant('pending'))();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get sentAt => dateTime().nullable()();
}

/// Caché cifrada del modo dueño (catálogo, clientes, turno) en JSON; antes estaba
/// en `SharedPreferences` en texto plano.
class CacheBlobs extends Table {
  TextColumn get key => text()();
  TextColumn get json => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Metadatos locales (cursor de sync, bloqueo del PIN, etc.).
class LocalMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [CatalogItems, Employees, OutboxEvents, LocalMeta, CacheBlobs])
class LocalDb extends _$LocalDb {
  LocalDb(super.e);

  @override
  int get schemaVersion => 1;

  // ─── Metadatos ────────────────────────────────────────────────────────────

  Future<String?> getMeta(String key) async =>
      (await (select(localMeta)..where((t) => t.key.equals(key))).getSingleOrNull())?.value;

  Future<void> setMeta(String key, String value) =>
      into(localMeta).insertOnConflictUpdate(LocalMetaCompanion.insert(key: key, value: value));

  Future<void> deleteMeta(String key) => (delete(localMeta)..where((t) => t.key.equals(key))).go();

  // ─── Caché del modo dueño ───────────────────────────────────────────────────

  Future<String?> getBlob(String key) async =>
      (await (select(cacheBlobs)..where((t) => t.key.equals(key))).getSingleOrNull())?.json;

  Future<void> setBlob(String key, String json) =>
      into(cacheBlobs).insertOnConflictUpdate(CacheBlobsCompanion.insert(key: key, json: json));

  Future<void> deleteBlob(String key) => (delete(cacheBlobs)..where((t) => t.key.equals(key))).go();

  // ─── Catálogo ─────────────────────────────────────────────────────────────

  Future<int> catalogCount() async {
    final c = catalogItems.id.count();
    return (await (selectOnly(catalogItems)..addColumns([c])).getSingle()).read(c) ?? 0;
  }

  Future<void> upsertCatalog(List<CatalogItemsCompanion> rows) => batch((b) {
        for (final r in rows) {
          b.insert(catalogItems, r, onConflict: DoUpdate((_) => r));
        }
      });

  Future<void> deleteCatalogIds(List<String> ids) =>
      (delete(catalogItems)..where((t) => t.id.isIn(ids))).go();

  Future<List<CatalogItem>> searchCatalog(String q, {int limit = 50}) {
    final like = '%${q.trim()}%';
    final query = select(catalogItems)
      ..orderBy([(t) => OrderingTerm.asc(t.name)])
      ..limit(limit);
    if (q.trim().isNotEmpty) {
      query.where((t) => t.name.like(like) | t.sku.equals(q.trim()) | t.barcode.equals(q.trim()));
    }
    return query.get();
  }

  // ─── Empleados ────────────────────────────────────────────────────────────

  Future<void> upsertEmployees(List<EmployeesCompanion> rows) => batch((b) {
        for (final r in rows) {
          b.insert(employees, r, onConflict: DoUpdate((_) => r));
        }
      });

  Future<void> deleteEmployeeIds(List<String> ids) =>
      (delete(employees)..where((t) => t.id.isIn(ids))).go();

  Future<List<Employee>> employeesWithPin() =>
      (select(employees)
            ..where((t) => t.pinHash.isNotNull())
            ..orderBy([(t) => OrderingTerm.asc(t.fullName)]))
          .get();

  Future<Employee?> employeeById(String id) =>
      (select(employees)..where((t) => t.id.equals(id))).getSingleOrNull();

  // ─── Outbox ───────────────────────────────────────────────────────────────

  Future<List<OutboxEvent>> pendingOutbox({String channel = 'device', int limit = 100}) =>
      (select(outboxEvents)
            ..where((t) => t.status.equals('pending') & t.channel.equals(channel))
            ..orderBy([(t) => OrderingTerm.asc(t.seq)])
            ..limit(limit))
          .get();

  Future<int> pendingOutboxCount() async {
    final c = outboxEvents.seq.count();
    final q = selectOnly(outboxEvents)
      ..addColumns([c])
      ..where(outboxEvents.status.equals('pending'));
    return (await q.getSingle()).read(c) ?? 0;
  }

  Stream<int> watchPendingOutboxCount() {
    final c = outboxEvents.seq.count();
    final q = selectOnly(outboxEvents)
      ..addColumns([c])
      ..where(outboxEvents.status.equals('pending'));
    return q.watchSingle().map((r) => r.read(c) ?? 0);
  }
}
