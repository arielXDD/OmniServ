import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'package:omniserv_mobile/core/db/local_db.dart';

/// Outbox genérico (M2.2): cada acción hecha en el teléfono se guarda primero en la
/// base local cifrada y después se envía al servidor. Si no hay red, espera.
///
/// El `event_id` es un UUIDv7 generado aquí: el servidor lo usa para no aplicar dos
/// veces el mismo evento aunque el teléfono lo reenvíe.
class Outbox {
  Outbox(this.db, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final LocalDb db;
  final DateTime Function() _clock;
  static const _uuid = Uuid();

  /// Guarda un evento. `payload` se serializa una sola vez y esos bytes exactos son
  /// los que se firman (SHA-256) y se envían.
  Future<String> enqueue({
    required String type,
    required Map<String, dynamic> payload,
    required String actorId,
    String channel = 'device',
    String? eventId,
  }) async {
    final id = eventId ?? _uuid.v7();
    await db.into(db.outboxEvents).insert(OutboxEventsCompanion.insert(
          eventId: id,
          eventType: type,
          channel: Value(channel),
          payload: jsonEncode(payload),
          actorId: actorId,
          clientTime: _clock().toUtc(),
        ));
    return id;
  }

  static String payloadHash(String payload) => sha256.convert(utf8.encode(payload)).toString();

  /// Cuerpo de `POST /device/sync/batch`. Se arma a mano para que `payload` viaje
  /// con los mismos bytes que se usaron para el hash (el servidor lo recalcula).
  static String batchBody(List<OutboxEvent> events) {
    final parts = events.map((e) => '{'
        '"event_id":${jsonEncode(e.eventId)},'
        '"event_type":${jsonEncode(e.eventType)},'
        '"actor_id":${jsonEncode(e.actorId)},'
        '"client_time":${jsonEncode(e.clientTime.toUtc().toIso8601String())},'
        '"payload_hash":${jsonEncode(payloadHash(e.payload))},'
        '"payload":${e.payload}'
        '}');
    return '{"events":[${parts.join(',')}]}';
  }

  Future<void> markApplied(Iterable<String> eventIds, DateTime at) =>
      (db.update(db.outboxEvents)..where((t) => t.eventId.isIn(eventIds.toList())))
          .write(OutboxEventsCompanion(status: const Value('applied'), sentAt: Value(at), lastError: const Value(null)));

  Future<void> markRejected(String eventId, String reason, DateTime at) =>
      (db.update(db.outboxEvents)..where((t) => t.eventId.equals(eventId)))
          .write(OutboxEventsCompanion(status: const Value('rejected'), sentAt: Value(at), lastError: Value(reason)));

  /// Fallo de red o del servidor: el evento sigue pendiente y se reintenta después.
  Future<void> markAttempt(Iterable<String> eventIds, String error) => db.customUpdate(
        'UPDATE outbox_events SET attempts = attempts + 1, last_error = ? WHERE event_id IN '
        '(${List.filled(eventIds.length, '?').join(',')})',
        variables: [Variable.withString(error), ...eventIds.map(Variable.withString)],
        updates: {db.outboxEvents},
      );

  /// Borra lo ya aplicado con más de [keep] de antigüedad (lo rechazado se conserva
  /// para que el dueño lo revise).
  Future<int> purgeApplied({Duration keep = const Duration(days: 7)}) =>
      (db.delete(db.outboxEvents)
            ..where((t) => t.status.equals('applied') & t.sentAt.isSmallerThanValue(_clock().toUtc().subtract(keep))))
          .go();

  Future<List<OutboxEvent>> rejected() =>
      (db.select(db.outboxEvents)
            ..where((t) => t.status.equals('rejected'))
            ..orderBy([(t) => OrderingTerm.desc(t.seq)]))
          .get();
}
