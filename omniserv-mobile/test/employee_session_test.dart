import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omniserv_mobile/core/auth/employee_session.dart';
import 'package:omniserv_mobile/core/db/local_db.dart';
import 'package:omniserv_mobile/modules/device/employee_lock_screen.dart';

// Hash generado por la API (Go, bcrypt costo 10) para el PIN 4821.
const goHash4821 = r'$2a$10$j3ChK6FcHXOIeiZS1veX7emB0sFPbq60HFaA7UPmSNKExb/vvgTAe';

/// Deja correr las consultas reales de la base (fuera del reloj falso del test).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late LocalDb db;
  var now = DateTime.utc(2026, 9, 25, 12);

  setUp(() async {
    now = DateTime.utc(2026, 9, 25, 12);
    db = LocalDb(NativeDatabase.memory());
    await db.upsertEmployees([
      EmployeesCompanion.insert(id: 'ana', fullName: 'Ana', role: 'cajero', pinHash: const Value(goHash4821)),
      EmployeesCompanion.insert(id: 'beto', fullName: 'Beto', role: 'admin', pinHash: const Value(goHash4821)),
    ]);
  });
  tearDown(() => db.close());

  EmployeeSession make({Future<bool> Function(String, String)? verifier}) => EmployeeSession(db,
      clock: () => now,
      idleTimeout: const Duration(minutes: 5),
      // Por defecto, bcrypt real; en las pruebas de bloqueo, uno rápido.
      verifier: verifier);

  test('verifica offline el hash bcrypt generado por el servidor', () async {
    final s = make();
    expect((await s.unlock('ana', '0000')).result, PinResult.wrong);
    expect((await s.unlock('ana', '4821')).result, PinResult.ok);
    expect(s.current?.fullName, 'Ana');
  });

  Future<bool> fast(String pin, String _) async => pin == '4821';

  test('5 fallos bloquean 1 minuto; el bloqueo sobrevive a reiniciar la app', () async {
    final s = make(verifier: fast);
    for (var i = 1; i <= 4; i++) {
      final r = await s.unlock('ana', '1111');
      expect(r.result, PinResult.wrong);
      expect(r.remaining, 5 - i);
    }
    final locked = await s.unlock('ana', '1111');
    expect(locked.result, PinResult.locked);
    expect(locked.lockedUntil, now.add(const Duration(minutes: 1)));

    // Aun con el PIN correcto, bloqueado; también en una sesión nueva (app reabierta).
    expect((await s.unlock('ana', '4821')).result, PinResult.locked);
    expect((await make(verifier: fast).unlock('ana', '4821')).result, PinResult.locked);
    // Otro empleado no queda bloqueado.
    expect((await s.unlock('beto', '4821')).result, PinResult.ok);

    now = now.add(const Duration(minutes: 1, seconds: 1));
    final s2 = make(verifier: fast);
    expect((await s2.unlock('ana', '1111')).result, PinResult.locked, reason: 'el 6.º fallo duplica el bloqueo');
    expect((await s2.lockedUntil('ana')), now.add(const Duration(minutes: 2)));
    now = now.add(const Duration(minutes: 3));
    expect((await s2.unlock('ana', '4821')).result, PinResult.ok);
    expect(await db.getMeta('pin_fail:ana'), isNull, reason: 'un acierto reinicia el contador');
  });

  test('el bloqueo crece hasta un máximo de 30 minutos', () {
    expect(EmployeeSession.lockFor(4), Duration.zero);
    expect(EmployeeSession.lockFor(5), const Duration(minutes: 1));
    expect(EmployeeSession.lockFor(7), const Duration(minutes: 4));
    expect(EmployeeSession.lockFor(50), const Duration(minutes: 30));
  });

  test('verificar sin entrar (autorizar una acción) no deja al empleado dentro', () async {
    final s = make(verifier: fast);
    expect((await s.unlock('beto', '4821', enter: false)).result, PinResult.ok);
    expect(s.isUnlocked, isFalse);
    expect((await s.unlock('beto', '0000', enter: false)).remaining, 4, reason: 'los fallos cuentan igual');
  });

  testWidgets('menú del bloqueo: entrar con correo y desvincular', (tester) async {
    var login = 0, unlink = 0;
    await tester.pumpWidget(MaterialApp(
      home: EmployeeLockScreen(
        session: make(verifier: fast),
        tenantName: 'Demo',
        onOwnerLogin: () => login++,
        onUnlink: () => unlink++,
      ),
    ));
    await settle(tester);
    await tester.tap(find.byKey(const Key('lock_menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entrar con correo (dueño)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lock_menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desvincular este teléfono'));
    await tester.pumpAndSettle();
    expect((login, unlink), (1, 1));
  });

  test('empleado sin PIN o inexistente no entra', () async {
    await db.upsertEmployees([EmployeesCompanion.insert(id: 'sinpin', fullName: 'X', role: 'cajero')]);
    final s = make(verifier: fast);
    expect((await s.unlock('sinpin', '4821')).result, PinResult.unknownEmployee);
    expect((await s.unlock('nadie', '4821')).result, PinResult.unknownEmployee);
  });

  test('inactividad: se bloquea al pasar el tiempo sin tocar la pantalla', () async {
    final s = make(verifier: fast);
    await s.unlock('ana', '4821');
    now = now.add(const Duration(minutes: 4));
    s.checkIdle();
    expect(s.isUnlocked, isTrue);
    s.touch();
    now = now.add(const Duration(minutes: 5));
    s.checkIdle();
    expect(s.isUnlocked, isFalse);
  });

  test('tras sincronizar: si al empleado le quitaron el PIN, sale', () async {
    final s = make(verifier: fast);
    await s.unlock('ana', '4821');
    await db.deleteEmployeeIds(['ana']);
    await s.revalidate();
    expect(s.isUnlocked, isFalse);
  });

  testWidgets('pantalla de bloqueo: elegir empleado, PIN incorrecto y correcto', (tester) async {
    // Pantalla de teléfono alta: el teclado completo visible.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final s = make(verifier: fast);
    await tester.pumpWidget(MaterialApp(home: EmployeeLockScreen(session: s, tenantName: 'Demo')));
    await settle(tester);
    expect(find.text('¿Quién usa el teléfono?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('employee_ana')));
    await tester.pumpAndSettle();

    for (final d in ['1', '1', '1', '1']) {
      await tester.tap(find.byKey(Key('pin_$d')));
    }
    await tester.pump();
    expect(find.text('••••'), findsOneWidget);
    await tester.tap(find.byKey(const Key('pin_enter')));
    await settle(tester);
    expect(find.textContaining('Te quedan 4 intentos'), findsOneWidget);

    for (final d in ['4', '8', '2', '1']) {
      await tester.tap(find.byKey(Key('pin_$d')));
    }
    await tester.pump();
    await tester.tap(find.byKey(const Key('pin_enter')));
    await settle(tester);
    expect(s.current?.id, 'ana');
    s.lock(); // cancela el temporizador de inactividad
    expect(s.isUnlocked, isFalse);
  });

  testWidgets('sin empleados con PIN: indica cómo asignarlo', (tester) async {
    await db.deleteEmployeeIds(['ana', 'beto']);
    await tester.pumpWidget(MaterialApp(home: EmployeeLockScreen(session: make(), tenantName: 'Demo')));
    await settle(tester);
    expect(find.byKey(const Key('no_employees')), findsOneWidget);
  });
}
