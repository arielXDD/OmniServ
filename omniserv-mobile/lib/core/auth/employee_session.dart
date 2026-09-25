import 'dart:async';
import 'dart:isolate';

import 'package:bcrypt/bcrypt.dart';
import 'package:flutter/foundation.dart';

import 'package:omniserv_mobile/core/db/local_db.dart';

enum PinResult { ok, wrong, locked, unknownEmployee }

class PinAttempt {
  const PinAttempt(this.result, {this.lockedUntil, this.remaining});

  final PinResult result;
  final DateTime? lockedUntil;

  /// Intentos que quedan antes del bloqueo (solo en `wrong`).
  final int? remaining;
}

/// Empleado que está usando el teléfono activado (M2.4).
///
/// - El PIN se verifica SIN red contra el hash bcrypt descargado en el sync (la base
///   local está cifrada, M2.1). bcrypt corre en otro isolate para no congelar la UI.
/// - Bloqueo por intentos, guardado en la base (no se reinicia cerrando la app):
///   5 fallos → 1 min; cada fallo extra duplica el bloqueo, hasta 30 min.
/// - Bloqueo por inactividad: sin tocar la pantalla [idleTimeout] (o al volver de
///   segundo plano después de ese tiempo) se pide el PIN otra vez.
class EmployeeSession extends ChangeNotifier {
  EmployeeSession(
    this.db, {
    DateTime Function()? clock,
    this.idleTimeout = const Duration(minutes: 5),
    Future<bool> Function(String pin, String hash)? verifier,
  })  : _clock = clock ?? DateTime.now,
        _verify = verifier ?? _bcryptVerify;

  final LocalDb db;
  final Duration idleTimeout;
  final DateTime Function() _clock;
  final Future<bool> Function(String pin, String hash) _verify;

  static const maxAttempts = 5;
  static const baseLock = Duration(minutes: 1);
  static const maxLock = Duration(minutes: 30);

  Employee? _current;
  DateTime _lastActivity = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _idleTimer;

  Employee? get current => _current;
  bool get isUnlocked => _current != null;

  static Future<bool> _bcryptVerify(String pin, String hash) =>
      Isolate.run(() {
        try {
          return BCrypt.checkpw(pin, hash);
        } catch (_) {
          return false;
        }
      });

  static Duration lockFor(int failures) {
    if (failures < maxAttempts) return Duration.zero;
    var d = baseLock;
    for (var i = maxAttempts; i < failures && d < maxLock; i++) {
      d *= 2;
    }
    return d > maxLock ? maxLock : d;
  }

  String _kFail(String id) => 'pin_fail:$id';
  String _kLock(String id) => 'pin_lock_until:$id';

  Future<DateTime?> lockedUntil(String employeeId) async {
    final raw = await db.getMeta(_kLock(employeeId));
    final until = raw == null ? null : DateTime.tryParse(raw);
    return until != null && until.isAfter(_clock().toUtc()) ? until : null;
  }

  /// Verifica el PIN. Con [enter] = false solo autoriza una acción (p. ej. desvincular
  /// el teléfono) sin dejar a ese empleado dentro; los fallos cuentan igual.
  Future<PinAttempt> unlock(String employeeId, String pin, {bool enter = true}) async {
    final emp = await db.employeeById(employeeId);
    final hash = emp?.pinHash;
    if (emp == null || hash == null || hash.isEmpty) return const PinAttempt(PinResult.unknownEmployee);

    final locked = await lockedUntil(employeeId);
    if (locked != null) return PinAttempt(PinResult.locked, lockedUntil: locked);

    if (await _verify(pin, hash)) {
      await db.deleteMeta(_kFail(employeeId));
      await db.deleteMeta(_kLock(employeeId));
      if (enter) {
        _current = emp;
        touch();
        notifyListeners();
      }
      return const PinAttempt(PinResult.ok);
    }

    final failures = int.parse(await db.getMeta(_kFail(employeeId)) ?? '0') + 1;
    await db.setMeta(_kFail(employeeId), '$failures');
    final lock = lockFor(failures);
    if (lock > Duration.zero) {
      final until = _clock().toUtc().add(lock);
      await db.setMeta(_kLock(employeeId), until.toIso8601String());
      return PinAttempt(PinResult.locked, lockedUntil: until);
    }
    return PinAttempt(PinResult.wrong, remaining: maxAttempts - failures);
  }

  /// Registrar actividad del usuario (toques en pantalla).
  void touch() {
    _lastActivity = _clock();
    _idleTimer?.cancel();
    if (_current != null) _idleTimer = Timer(idleTimeout, checkIdle);
  }

  /// Bloquea si pasó el tiempo de inactividad (también al volver de segundo plano).
  void checkIdle() {
    if (_current != null && _clock().difference(_lastActivity) >= idleTimeout) lock();
  }

  void lock() {
    _idleTimer?.cancel();
    if (_current == null) return;
    _current = null;
    notifyListeners();
  }

  /// Tras un sync: si el empleado actual fue suspendido o perdió el PIN, sale.
  Future<void> revalidate() async {
    final c = _current;
    if (c == null) return;
    final fresh = await db.employeeById(c.id);
    if (fresh == null || fresh.pinHash == null || fresh.pinHash != c.pinHash) {
      lock();
    } else if (fresh != c) {
      _current = fresh;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    super.dispose();
  }
}
