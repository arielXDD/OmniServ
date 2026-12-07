import 'package:flutter/material.dart';

import 'package:omniserv_mobile/core/auth/employee_session.dart';
import 'package:omniserv_mobile/core/device_runtime.dart';
import 'package:omniserv_mobile/core/sync/background_sync.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/modules/activation/activation_screen.dart';
import 'package:omniserv_mobile/modules/device/device_home_screen.dart';
import 'package:omniserv_mobile/modules/device/employee_lock_screen.dart';
import 'package:omniserv_mobile/modules/device/unlink_dialog.dart';
import 'package:omniserv_mobile/modules/owner/login_screen.dart';

/// Contenedor del teléfono activado: sin empleado identificado muestra el bloqueo
/// con PIN; con empleado, el inicio. Registra la actividad (toques) para el bloqueo
/// por inactividad y vuelve a pedir el PIN si la app estuvo en segundo plano más
/// del tiempo permitido (M2.4).
class DeviceShell extends StatefulWidget {
  const DeviceShell({super.key});

  @override
  State<DeviceShell> createState() => _DeviceShellState();
}

class _DeviceShellState extends State<DeviceShell> with WidgetsBindingObserver {
  EmployeeSession? _session;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    deviceRuntime.session.then((s) {
      if (mounted) setState(() => _session = s);
    });
    // Sync periódica aunque la app esté cerrada (M2.5).
    BackgroundSync.schedule().catchError((_) {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _session?.checkIdle();
  }

  Future<void> _syncFromLock() async {
    try {
      await (await deviceRuntime.sync).run();
      await _session?.revalidate();
    } on DeviceRevokedException catch (e) {
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => ActivationScreen(initialError: e.message)),
        (_) => false,
      );
    }
  }

  /// El dueño que pagó crea su PIN desde el teléfono y se sincroniza para poder entrar.
  Future<String?> _createOwnerPin(String pin) async {
    try {
      await api.post('/device/owner-pin', {'pin': pin});
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Necesitas conexión a internet para crear tu PIN.';
    }
    await _syncFromLock();
    return null;
  }

  void _ownerLogin() =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen()));

  /// Desvincular desde el teléfono: un dueño/admin lo autoriza con su PIN, el servidor
  /// revoca la sesión del dispositivo y aquí se borra todo lo local.
  Future<void> _unlink() async {
    final s = _session;
    if (s == null) return;
    final actorId = await showUnlinkAuthDialog(context, s);
    if (actorId == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await api.post('/device/unlink', {'actor_id': actorId});
    } on DeviceRevokedException {
      // Ya estaba desvinculado en el servidor: se borra igual.
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      return;
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Necesitas conexión a internet para desvincular el teléfono.')),
      );
      return;
    }
    await api.clearDeviceSession();
    await deviceRuntime.wipe();
    await BackgroundSync.cancel().catchError((_) {});
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const ActivationScreen(initialError: 'Teléfono desvinculado. Puedes activarlo con otro código.'),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _session;
    if (s == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => s.isUnlocked
          ? Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) => s.touch(),
              child: DeviceHomeScreen(key: ValueKey(s.current!.id), session: s),
            )
          : EmployeeLockScreen(
              session: s,
              tenantName: api.device?.tenantName ?? 'OmniServ',
              onSync: _syncFromLock,
              onOwnerLogin: _ownerLogin,
              onUnlink: _unlink,
              onCreateOwnerPin: _createOwnerPin,
            ),
    );
  }
}
