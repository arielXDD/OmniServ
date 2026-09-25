import 'package:flutter/material.dart';

import 'package:omniserv_mobile/core/auth/employee_session.dart';
import 'package:omniserv_mobile/core/device_runtime.dart';
import 'package:omniserv_mobile/core/sync/background_sync.dart';
import 'package:omniserv_mobile/core/net/api_client.dart';
import 'package:omniserv_mobile/modules/activation/activation_screen.dart';
import 'package:omniserv_mobile/modules/device/device_home_screen.dart';
import 'package:omniserv_mobile/modules/device/employee_lock_screen.dart';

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
            ),
    );
  }
}
